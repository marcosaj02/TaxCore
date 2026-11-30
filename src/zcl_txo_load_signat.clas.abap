CLASS zcl_txo_load_signat DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             cnpj        TYPE string,
             person_name TYPE string,
             cpf         TYPE string,
             role_code   TYPE string,
             email       TYPE string,
             phone       TYPE string,
             is_primary  TYPE string,
             valid_from  TYPE string,
             valid_to    TYPE string,
           END OF ty_payload.

    TYPES: BEGIN OF ty_parent,
             cnpj_uuid  TYPE sysuuid_x16,
             valid_from TYPE d,
             valid_to   TYPE d,
           END OF ty_parent,
           ty_parents TYPE STANDARD TABLE OF ty_parent WITH EMPTY KEY.

    " Versões do CNPJ (status N, V ou A), da mais recente para a mais antiga
    CLASS-METHODS get_parents
      IMPORTING iv_cnpj           TYPE string
      RETURNING VALUE(rt_parents) TYPE ty_parents.

    " A função existe e está ativa na lista técnica SIGNAT_ROLE?
    CLASS-METHODS role_exists
      IMPORTING iv_role      TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_load_signat IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'SIGNAT'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " Obrigatórias conforme o BO: CNPJ, nome, CPF, função e início de vigência.
    " E-mail e telefone são opcionais (minimização de dados, LGPD).
    rt_cols = VALUE #(
      ( name = 'cnpj'        required = abap_true )
      ( name = 'person_name' required = abap_true )
      ( name = 'cpf'         required = abap_true )
      ( name = 'role_code'   required = abap_true )
      ( name = 'email'       required = abap_false )
      ( name = 'phone'       required = abap_false )
      ( name = 'is_primary'  required = abap_false )
      ( name = 'valid_from'  required = abap_true )
      ( name = 'valid_to'    required = abap_false )
      ( name = 'action'      required = abap_false ) ).
  ENDMETHOD.


  METHOD get_parents.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    lv_cnpj14 = iv_cnpj.
    SELECT cnpj_uuid, valid_from, valid_to
      FROM ztxo_cnpj
      WHERE cnpj   = @lv_cnpj14
        AND status IN ( 'N', 'V', 'A' )
      ORDER BY valid_from DESCENDING
      INTO TABLE @rt_parents.
  ENDMETHOD.


  METHOD role_exists.
    DATA lv_code30 TYPE c LENGTH 30.
    lv_code30 = iv_role.
    SELECT SINGLE @abap_true
      FROM ztxo_codelist
      WHERE list_name = 'SIGNAT_ROLE'
        AND code      = @lv_code30
        AND is_active = 'X'
      INTO @rv_ok.
    IF sy-subrc <> 0.
      rv_ok = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    " LGPD: nenhuma mensagem de erro repete o CPF ou o e-mail informados.
    DATA lt_err    TYPE string_table.
    DATA lt_warn   TYPE string_table.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_st_f   TYPE c LENGTH 1.
    DATA lv_st_t   TYPE c LENGTH 1.
    DATA lv_init   TYPE d.
    DATA lv_cnt    TYPE i.
    DATA lv_cpf11  TYPE c LENGTH 11.
    DATA lv_role4  TYPE c LENGTH 4.

    DATA(lv_cnpj)    = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_name)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'person_name' ).
    DATA(lv_cpf)     = zcl_txo_cpf=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cpf' ) ).
    DATA(lv_role)    = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'role_code' ) ).
    DATA(lv_mail)    = to_lower( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'email' ) ).
    DATA(lv_phone)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'phone' ).
    DATA(lv_primary) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'is_primary' ) ).
    DATA(lv_action)  = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " CNPJ do estabelecimento
    IF lv_cnpj IS INITIAL.
      APPEND |cnpj é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cnpj=>is_valid( lv_cnpj ) = abap_false.
      APPEND |CNPJ inválido (formato ou dígito).| TO lt_err.
    ENDIF.

    " Nome
    IF lv_name IS INITIAL.
      APPEND |person_name é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_name ) > 160.
      APPEND |person_name excede 160 caracteres.| TO lt_err.
    ENDIF.

    " CPF (ORG-VAL-026): a mensagem não traz o valor
    IF lv_cpf IS INITIAL.
      APPEND |cpf é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cpf=>is_valid( lv_cpf ) = abap_false.
      APPEND |CPF inválido (11 dígitos e dígito verificador).| TO lt_err.
    ENDIF.

    " Função (ORG-VAL-029)
    IF lv_role IS INITIAL.
      APPEND |role_code é obrigatório.| TO lt_err.
    ELSEIF role_exists( lv_role ) = abap_false.
      APPEND |role_code { lv_role } fora da lista.| TO lt_err.
    ENDIF.

    " E-mail (ORG-VAL-027) e telefone
    IF strlen( lv_mail ) > 241.
      APPEND |email excede 241 caracteres.| TO lt_err.
    ELSEIF lv_mail IS NOT INITIAL AND NOT matches( val = lv_mail pcre = `[^@\s]+@[^@\s]+\.[^@\s]+` ).
      APPEND |E-mail inválido.| TO lt_err.
    ENDIF.
    IF strlen( lv_phone ) > 20.
      APPEND |phone excede 20 caracteres.| TO lt_err.
    ENDIF.

    " Principal
    IF lv_primary IS NOT INITIAL AND lv_primary <> 'X'.
      APPEND |is_primary: use X ou deixe vazio.| TO lt_err.
    ELSEIF lv_primary = 'X' AND lv_mail IS INITIAL.
      APPEND |E-mail é recomendado para o principal.| TO lt_warn.
    ENDIF.

    IF lv_action IS NOT INITIAL AND lv_action <> 'CREATE'.
      APPEND |action: só CREATE é permitido.| TO lt_err.
    ENDIF.

    " Vigência
    zcl_txo_load_util=>parse_date( EXPORTING iv_text = lv_txt_f IMPORTING ev_date = lv_from ev_state = lv_st_f ).
    zcl_txo_load_util=>parse_date( EXPORTING iv_text = lv_txt_t IMPORTING ev_date = lv_to   ev_state = lv_st_t ).
    IF lv_st_f = 'E'.
      APPEND |valid_from é obrigatório.| TO lt_err.
    ELSEIF lv_st_f = 'X'.
      APPEND |valid_from: data inválida.| TO lt_err.
    ENDIF.
    IF lv_st_t = 'X'.
      APPEND |valid_to: data inválida.| TO lt_err.
    ENDIF.
    IF lv_st_f = 'O' AND lv_st_t <> 'X'
       AND zcl_txo_validity=>is_valid_range( iv_from = lv_from iv_to = lv_to ) = abap_false.
      APPEND |Vigência: início maior que o fim.| TO lt_err.
    ENDIF.

    " Regras de banco: só com a linha íntegra
    IF lt_err IS INITIAL.
      DATA(lt_parents) = get_parents( lv_cnpj ).
      IF lt_parents IS INITIAL.
        APPEND |CNPJ não cadastrado: cadastre antes o CNPJ.| TO lt_err.
      ELSEIF zcl_txo_load_util=>gv_skip_validity = abap_false.
        " Vigência dentro da vigência de alguma versão do CNPJ (ORG-VAL-028)
        DATA lv_parent_uuid TYPE sysuuid_x16.
        CLEAR lv_parent_uuid.
        LOOP AT lt_parents INTO DATA(ls_par).
          IF zcl_txo_validity=>is_inside( iv_from  = lv_from
                                          iv_to    = lv_to
                                          iv_pfrom = ls_par-valid_from
                                          iv_pto   = ls_par-valid_to ) = abap_true.
            lv_parent_uuid = ls_par-cnpj_uuid.
            EXIT.
          ENDIF.
        ENDLOOP.

        IF lv_parent_uuid IS INITIAL.
          APPEND |Vigência fora da vigência do CNPJ.| TO lt_err.
        ELSE.
          lv_cpf11 = lv_cpf.
          lv_role4 = lv_role.
          DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).

          " Mesma pessoa na mesma função com vigência sobreposta
          SELECT COUNT( * )
            FROM ztxo_signat
            WHERE cnpj_uuid  =  @lv_parent_uuid
              AND role_code  =  @lv_role4
              AND cpf        =  @lv_cpf11
              AND status     IN ( 'N', 'V', 'A' )
              AND valid_from <= @lv_to_eff
              AND ( valid_to = @lv_init OR valid_to >= @lv_from )
            INTO @lv_cnt.
          IF lv_cnt > 0.
            APPEND |Pessoa já cadastrada nesta função e vigência.| TO lt_err.
          ELSEIF lv_primary = 'X'.
            " Um principal por CNPJ/função/vigência (ORG-VAL-030)
            SELECT COUNT( * )
              FROM ztxo_signat
              WHERE cnpj_uuid  =  @lv_parent_uuid
                AND role_code  =  @lv_role4
                AND is_primary =  'X'
                AND status     IN ( 'N', 'V', 'A' )
                AND valid_from <= @lv_to_eff
                AND ( valid_to = @lv_init OR valid_to >= @lv_from )
              INTO @lv_cnt.
            IF lv_cnt > 0.
              APPEND |Já existe principal nesta função e vigência.| TO lt_err.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'        iv_val = lv_cnpj    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'person_name' iv_val = lv_name    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cpf'         iv_val = lv_cpf     CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'role_code'   iv_val = lv_role    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'email'       iv_val = lv_mail    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'phone'       iv_val = lv_phone   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'is_primary'  iv_val = lv_primary CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'  iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'    iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action = 'CREATE'.
    " Principal: um por CNPJ/função, de qualquer pessoa. Demais: mesma pessoa e função.
    IF lv_primary = 'X'.
      rs_result-overlap_group = |{ lv_cnpj }\|{ lv_role }\|PRIMARY|.
    ELSE.
      rs_result-overlap_group = |{ lv_cnpj }\|{ lv_role }\|{ lv_cpf }|.
    ENDIF.
    rs_result-nat_key    = |{ lv_cnpj }\|{ lv_role }\|{ lv_cpf }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
    rs_result-valid_from = lv_from.
    rs_result-valid_to   = lv_to.

    IF lt_err IS NOT INITIAL.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ELSEIF lt_warn IS NOT INITIAL.
      rs_result-status = 'WN'.
      rs_result-text   = concat_lines_of( table = lt_warn sep = | \| | ).
    ELSE.
      rs_result-status = 'VA'.
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    " Cria o signatário como filho do CNPJ por EML (CREATE BY \_Signat), no MESMO BO
    " da tela: as validações (CPF, e-mail, principal único, vigência) valem também
    " para a carga.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj\_Signat.
    DATA ls_p      TYPE ty_payload.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_state  TYPE c LENGTH 1.
    DATA lv_parent TYPE sysuuid_x16.
    DATA ls_out    TYPE zif_txo_load_entity=>ty_commit_out.
    DATA lt_bad    TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    LOOP AT it_rows INTO DATA(ls_in).
      CLEAR: ls_p, lv_parent.
      xco_cp_json=>data->from_string( ls_in-payload_json )->write_to( REF #( ls_p ) ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_from IMPORTING ev_date = lv_from ev_state = lv_state ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_to   IMPORTING ev_date = lv_to   ev_state = lv_state ).

      " Versão do CNPJ cuja vigência contém a do signatário
      LOOP AT get_parents( ls_p-cnpj ) INTO DATA(ls_par).
        IF zcl_txo_validity=>is_inside( iv_from  = lv_from
                                        iv_to    = lv_to
                                        iv_pfrom = ls_par-valid_from
                                        iv_pto   = ls_par-valid_to ) = abap_true.
          lv_parent = ls_par-cnpj_uuid.
          EXIT.
        ENDIF.
      ENDLOOP.

      IF lv_parent IS INITIAL.
        APPEND ls_in-row_no TO lt_bad.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( CnpjUuid  = lv_parent
                      %is_draft = if_abap_behv=>mk-off
                      %target   = VALUE #( ( %cid        = |ROW{ ls_in-row_no }|
                                             %is_draft   = if_abap_behv=>mk-off
                                             PersonName  = ls_p-person_name
                                             Cpf         = ls_p-cpf
                                             RoleCode    = ls_p-role_code
                                             Email       = ls_p-email
                                             Phone       = ls_p-phone
                                             IsPrimary   = ls_p-is_primary
                                             ValidFrom   = lv_from
                                             ValidTo     = lv_to ) ) ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj
        ENTITY Cnpj
          CREATE BY \_Signat
            FIELDS ( PersonName Cpf RoleCode Email Phone IsPrimary ValidFrom ValidTo )
            WITH lt_create
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).
    ENDIF.

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.

      IF line_exists( lt_bad[ table_line = ls_in-row_no ] ).
        ls_out-text = `CNPJ pai não encontrado para a vigência.`.
      ELSE.
        ASSIGN ls_mapped-signat[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
        IF sy-subrc = 0 AND NOT line_exists( ls_failed-signat[ KEY cid %cid = lv_cid ] ).
          ls_out-ok          = abap_true.
          ls_out-target_uuid = <ls_map>-SigUuid.
        ELSE.
          ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o signatário (regra do BO ou CNPJ em edição).` ).
        ENDIF.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

