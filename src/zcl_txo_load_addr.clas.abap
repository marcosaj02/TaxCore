CLASS zcl_txo_load_addr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             cnpj              TYPE string,
             addr_type         TYPE string,
             country           TYPE string,
             uf                TYPE string,
             municipality_code TYPE string,
             city              TYPE string,
             district          TYPE string,
             street            TYPE string,
             house_no          TYPE string,
             complement        TYPE string,
             postal_code       TYPE string,
             valid_from        TYPE string,
             valid_to          TYPE string,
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

    " O tipo existe e está ativo na lista técnica ADDR_TYPE?
    CLASS-METHODS type_exists
      IMPORTING iv_type      TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_load_addr IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'ADDR'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " Obrigatórias conforme o BO: CNPJ, tipo, UF, logradouro e início de vigência.
    rt_cols = VALUE #(
      ( name = 'cnpj'              required = abap_true )
      ( name = 'addr_type'         required = abap_true )
      ( name = 'country'           required = abap_false )
      ( name = 'uf'                required = abap_true )
      ( name = 'municipality_code' required = abap_false )
      ( name = 'city'              required = abap_false )
      ( name = 'district'          required = abap_false )
      ( name = 'street'            required = abap_true )
      ( name = 'house_no'          required = abap_false )
      ( name = 'complement'        required = abap_false )
      ( name = 'postal_code'       required = abap_false )
      ( name = 'valid_from'        required = abap_true )
      ( name = 'valid_to'          required = abap_false )
      ( name = 'action'            required = abap_false ) ).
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


  METHOD type_exists.
    DATA lv_code30 TYPE c LENGTH 30.
    lv_code30 = iv_type.
    SELECT SINGLE @abap_true
      FROM ztxo_codelist
      WHERE list_name = 'ADDR_TYPE'
        AND code      = @lv_code30
        AND is_active = 'X'
      INTO @rv_ok.
    IF sy-subrc <> 0.
      rv_ok = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err    TYPE string_table.
    DATA lt_warn   TYPE string_table.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_st_f   TYPE c LENGTH 1.
    DATA lv_st_t   TYPE c LENGTH 1.
    DATA lv_init   TYPE d.
    DATA lv_cnt    TYPE i.

    DATA(lv_cnpj)    = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_type)    = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'addr_type' ) ).
    DATA(lv_country) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'country' ) ).
    DATA(lv_uf)      = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'uf' ) ).
    DATA(lv_mun)     = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'municipality_code' ).
    DATA(lv_city)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'city' ).
    DATA(lv_dist)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'district' ).
    DATA(lv_street)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'street' ).
    DATA(lv_house)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'house_no' ).
    DATA(lv_compl)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'complement' ).
    DATA(lv_cep)     = replace( val  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'postal_code' )
                                pcre = `[.\-/ ]` with = `` occ = 0 ).
    DATA(lv_action)  = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    IF lv_country IS INITIAL.
      lv_country = 'BRA'.
    ENDIF.

    " CNPJ do estabelecimento
    IF lv_cnpj IS INITIAL.
      APPEND |cnpj é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cnpj=>is_valid( lv_cnpj ) = abap_false.
      APPEND |CNPJ inválido (formato ou dígito).| TO lt_err.
    ENDIF.

    " Tipo de endereço (lista técnica ADDR_TYPE)
    IF lv_type IS INITIAL.
      APPEND |addr_type é obrigatório.| TO lt_err.
    ELSEIF type_exists( lv_type ) = abap_false.
      APPEND |addr_type { lv_type } fora da lista.| TO lt_err.
    ENDIF.

    " País, UF e município (ORG-VAL-023)
    IF NOT matches( val = lv_country pcre = `[A-Z]{3}` ).
      APPEND |country: use 3 letras (ex.: BRA).| TO lt_err.
    ELSEIF lv_country = 'BRA'.
      IF zcl_txo_region=>is_active_uf( lv_uf ) = abap_false.
        APPEND |UF inválida ou inativa.| TO lt_err.
      ENDIF.
      IF lv_mun IS NOT INITIAL AND NOT matches( val = lv_mun pcre = `\d{7}` ).
        APPEND |municipality_code: informe 7 dígitos (IBGE).| TO lt_err.
      ENDIF.
    ENDIF.

    " Logradouro e tamanhos
    IF lv_street IS INITIAL.
      APPEND |street é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_street ) > 60.
      APPEND |street excede 60 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_house ) > 10.
      APPEND |house_no excede 10 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_city ) > 60.
      APPEND |city excede 60 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_dist ) > 60.
      APPEND |district excede 60 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_compl ) > 60.
      APPEND |complement excede 60 caracteres.| TO lt_err.
    ENDIF.

    " CEP: só alerta (ORG-VAL-022)
    IF lv_cep IS NOT INITIAL AND NOT matches( val = lv_cep pcre = `\d{8}` ).
      APPEND |postal_code: CEP deveria ter 8 dígitos.| TO lt_warn.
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
        " Vigência dentro da vigência de alguma versão do CNPJ (ORG-VAL-025)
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
        ELSEIF lv_type = 'FI'.
          " Um endereço fiscal por vigência no mesmo CNPJ (ORG-VAL-024)
          DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
          SELECT COUNT( * )
            FROM ztxo_addr
            WHERE cnpj_uuid  =  @lv_parent_uuid
              AND addr_type  =  'FI'
              AND status     IN ( 'N', 'V', 'A' )
              AND valid_from <= @lv_to_eff
              AND ( valid_to = @lv_init OR valid_to >= @lv_from )
            INTO @lv_cnt.
          IF lv_cnt > 0.
            APPEND |Já existe endereço fiscal na vigência.| TO lt_err.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'              iv_val = lv_cnpj    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'addr_type'         iv_val = lv_type    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'country'           iv_val = lv_country CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'uf'                iv_val = lv_uf      CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'municipality_code' iv_val = lv_mun     CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'city'              iv_val = lv_city    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'district'          iv_val = lv_dist    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'street'            iv_val = lv_street  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'house_no'          iv_val = lv_house   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'complement'        iv_val = lv_compl   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'postal_code'       iv_val = lv_cep     CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'        iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'          iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action = 'CREATE'.
    IF lv_type = 'FI'.
      rs_result-overlap_group = |{ lv_cnpj }\|FI|.
    ELSE.
      rs_result-overlap_group = |{ lv_cnpj }\|{ lv_type }\|{ lv_street }\|{ lv_house }|.
    ENDIF.
    rs_result-nat_key    = |{ lv_cnpj }\|{ lv_type }\|{ lv_street }\|{ lv_house }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    " Cria o endereço como filho do CNPJ por EML (CREATE BY \_Addr), no MESMO BO da
    " tela: as validações do endereço (UF, CEP, vigência, um fiscal por vigência)
    " valem também para a carga.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj\_Addr.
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

      " Versão do CNPJ cuja vigência contém a do endereço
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
                      %target   = VALUE #( ( %cid             = |ROW{ ls_in-row_no }|
                                             %is_draft        = if_abap_behv=>mk-off
                                             AddrType         = ls_p-addr_type
                                             Country          = ls_p-country
                                             Uf               = ls_p-uf
                                             MunicipalityCode = ls_p-municipality_code
                                             City             = ls_p-city
                                             District         = ls_p-district
                                             Street           = ls_p-street
                                             HouseNo          = ls_p-house_no
                                             Complement       = ls_p-complement
                                             PostalCode       = ls_p-postal_code
                                             ValidFrom        = lv_from
                                             ValidTo          = lv_to ) ) ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj
        ENTITY Cnpj
          CREATE BY \_Addr
            FIELDS ( AddrType Country Uf MunicipalityCode City District Street
                     HouseNo Complement PostalCode ValidFrom ValidTo )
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
        ASSIGN ls_mapped-addr[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
        IF sy-subrc = 0 AND NOT line_exists( ls_failed-addr[ KEY cid %cid = lv_cid ] ).
          ls_out-ok          = abap_true.
          ls_out-target_uuid = <ls_map>-AddrUuid.
        ELSE.
          ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o endereço (regra do BO ou CNPJ em edição).` ).
        ENDIF.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

