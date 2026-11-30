CLASS zcl_txo_load_ie DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             cnpj           TYPE string,
             uf             TYPE string,
             state_reg      TYPE string,
             is_exempt      TYPE string,
             fiscal_profile TYPE string,
              is_default     TYPE string,
             valid_from     TYPE string,
             valid_to       TYPE string,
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
ENDCLASS.



CLASS ZCL_TXO_LOAD_IE IMPLEMENTATION.


  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'IE'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " Obrigatórias conforme o BO: CNPJ, UF e início de vigência.
    " A IE em si é obrigatória, salvo se is_exempt = X.
    rt_cols = VALUE #(
      ( name = 'cnpj'           required = abap_true )
      ( name = 'uf'             required = abap_true )
      ( name = 'state_reg'      required = abap_false )
      ( name = 'is_exempt'      required = abap_false )
      ( name = 'fiscal_profile' required = abap_false )
      ( name = 'is_default'     required = abap_false )
      ( name = 'valid_from'     required = abap_true )
      ( name = 'valid_to'       required = abap_false )
      ( name = 'action'         required = abap_false ) ).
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


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err    TYPE string_table.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_st_f   TYPE c LENGTH 1.
    DATA lv_st_t   TYPE c LENGTH 1.
    DATA lv_init   TYPE d.
    DATA lv_cnt    TYPE i.
    DATA lv_uf2    TYPE c LENGTH 2.

    DATA(lv_cnpj)    = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_uf)      = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'uf' ) ).
    DATA(lv_reg)     = to_upper( replace( val  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'state_reg' )
                                          pcre = `[.\-/ ]` with = `` occ = 0 ) ).
    DATA(lv_exempt)  = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'is_exempt' ) ).
    DATA(lv_profile) = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'fiscal_profile' ).
    DATA(lv_default) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'is_default' ) ).
    DATA(lv_action)  = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " CNPJ do estabelecimento
    IF lv_cnpj IS INITIAL.
      APPEND |cnpj é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cnpj=>is_valid( lv_cnpj ) = abap_false.
      APPEND |CNPJ inválido (formato ou dígito).| TO lt_err.
    ENDIF.

    " UF (ORG-VAL-011)
    IF zcl_txo_region=>is_active_uf( lv_uf ) = abap_false.
      APPEND |UF inválida ou inativa.| TO lt_err.
    ENDIF.

    " IE ou isenta (ORG-VAL-012, parcial: o formato por UF depende do Fiscal)
    IF lv_exempt IS NOT INITIAL AND lv_exempt <> 'X'.
      APPEND |is_exempt: use X ou deixe vazio.| TO lt_err.
    ELSEIF lv_exempt = 'X'.
      IF lv_reg IS NOT INITIAL.
        APPEND |IE isenta: deixe state_reg vazio.| TO lt_err.
      ENDIF.
    ELSEIF lv_reg IS INITIAL.
      APPEND |state_reg é obrigatório (ou is_exempt = X).| TO lt_err.
    ELSEIF NOT matches( val = lv_reg pcre = `[0-9A-Z]{1,20}` ).
      APPEND |state_reg: use só letras e números (até 20).| TO lt_err.
    ENDIF.

    IF lv_default IS NOT INITIAL AND lv_default <> 'X'.
      APPEND |is_default: use X ou deixe vazio.| TO lt_err.
    ENDIF.

    IF strlen( lv_profile ) > 40.
      APPEND |fiscal_profile excede 40 caracteres.| TO lt_err.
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
        " Vigência dentro da vigência de alguma versão do CNPJ (ORG-VAL-020)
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
          " IE já existente na mesma UF com vigência sobreposta (ORG-VAL-013/014)
          lv_uf2 = lv_uf.
          DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
          SELECT COUNT( * )
            FROM ztxo_ie
            WHERE cnpj_uuid  =  @lv_parent_uuid
              AND uf         =  @lv_uf2
              AND status     IN ( 'N', 'V', 'A' )
              AND valid_from <= @lv_to_eff
              AND ( valid_to = @lv_init OR valid_to >= @lv_from )
            INTO @lv_cnt.
          IF lv_cnt > 0.
            APPEND |IE já existe na UF com vigência sobreposta.| TO lt_err.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    " ORG-VAL-012: IE isenta só se o parâmetro ALLOW_IE_EXEMPT permitir. Vale o escopo mais
    " específico (IE > CNPJ > RAIZ > GLOBAL); sem parâmetro, não permite.
    IF lt_err IS INITIAL AND lv_exempt = 'X'.
      IF zcl_txo_param_resolver=>get_boolean( iv_code = 'ALLOW_IE_EXEMPT'
                                              iv_cnpj = lv_cnpj
                                              iv_uf   = lv_uf
                                              iv_date = lv_from ) = abap_false.
        APPEND |IE isenta não permitida (ALLOW_IE_EXEMPT).| TO lt_err.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'           iv_val = lv_cnpj    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'uf'             iv_val = lv_uf      CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'state_reg'      iv_val = lv_reg     CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'is_exempt'      iv_val = lv_exempt  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'fiscal_profile' iv_val = lv_profile CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'is_default'     iv_val = lv_default CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'     iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'       iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-nat_key       = |{ lv_cnpj }\|{ lv_uf }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
    rs_result-overlap_group = |{ lv_cnpj }\|{ lv_uf }|.
    rs_result-valid_from    = lv_from.
    rs_result-valid_to      = lv_to.

    IF lt_err IS INITIAL.
      rs_result-status = 'VA'.
    ELSE.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    " Cria a IE como filha do CNPJ por EML (CREATE BY \_Ie), no MESMO BO da tela:
    " as validações da IE (UF, IE ou isenta, vigência) valem também para a carga.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj\_Ie.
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

      " Versão do CNPJ cuja vigência contém a da IE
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
                      %target   = VALUE #( ( %cid          = |ROW{ ls_in-row_no }|
                                             %is_draft     = if_abap_behv=>mk-off
                                             Uf            = ls_p-uf
                                             StateReg      = ls_p-state_reg
                                             IsExempt      = ls_p-is_exempt
                                             FiscalProfile = ls_p-fiscal_profile
                                              IsDefault     = ls_p-is_default
                                             ValidFrom     = lv_from
                                             ValidTo       = lv_to ) ) ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj
        ENTITY Cnpj
          CREATE BY \_Ie
            FIELDS ( Uf StateReg IsExempt FiscalProfile IsDefault ValidFrom ValidTo )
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
        ASSIGN ls_mapped-ie[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
        IF sy-subrc = 0 AND NOT line_exists( ls_failed-ie[ KEY cid %cid = lv_cid ] ).
          ls_out-ok          = abap_true.
          ls_out-target_uuid = <ls_map>-IeUuid.
        ELSE.
          ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar a IE (regra do BO ou CNPJ em edição).` ).
        ENDIF.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
