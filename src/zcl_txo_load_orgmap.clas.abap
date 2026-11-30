CLASS zcl_txo_load_orgmap DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_payload,
             cnpj         TYPE string,
             company_code TYPE string,
             plant        TYPE string,
             fiscal_unit  TYPE string,
              business_place TYPE string,
              source_system  TYPE string,
             valid_from   TYPE string,
             valid_to     TYPE string,
           END OF ty_payload.

    TYPES: BEGIN OF ty_parent,
             cnpj_uuid  TYPE sysuuid_x16,
             valid_from TYPE d,
             valid_to   TYPE d,
           END OF ty_parent,
           ty_parents TYPE STANDARD TABLE OF ty_parent WITH EMPTY KEY.

    CLASS-METHODS get_parents
      IMPORTING iv_cnpj           TYPE string
      RETURNING VALUE(rt_parents) TYPE ty_parents.
ENDCLASS.


CLASS zcl_txo_load_orgmap IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'ORGMAP'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'cnpj'         required = abap_true )
      ( name = 'company_code' required = abap_true )
      ( name = 'plant'        required = abap_false )
      ( name = 'fiscal_unit'  required = abap_false )
       ( name = 'business_place' required = abap_true )
       ( name = 'source_system'  required = abap_false )
      ( name = 'valid_from'   required = abap_true )
      ( name = 'valid_to'     required = abap_false )
      ( name = 'action'       required = abap_false ) ).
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
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_comp4  TYPE c LENGTH 4.
    DATA lv_plant4 TYPE c LENGTH 4.

    DATA(lv_cnpj)   = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_comp)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'company_code' ) ) ).
    DATA(lv_plant)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'plant' ) ) ).
    DATA(lv_unit)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'fiscal_unit' ) ) ).
    DATA(lv_bp)     = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'business_place' ) ) ).
    DATA(lv_srcsys) = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'source_system' ) ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    IF lv_cnpj IS INITIAL.
      APPEND |cnpj é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cnpj=>is_valid( lv_cnpj ) = abap_false.
      APPEND |CNPJ inválido (formato ou dígito).| TO lt_err.
    ENDIF.
    IF NOT matches( val = lv_comp pcre = `[0-9A-Z]{1,4}` ).
      APPEND |company_code: use até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_plant IS NOT INITIAL AND NOT matches( val = lv_plant pcre = `[0-9A-Z]{1,4}` ).
      APPEND |plant: use até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_bp IS INITIAL OR NOT matches( val = lv_bp pcre = `[0-9A-Z]{1,4}` ).
      APPEND |business_place: informe até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_unit IS NOT INITIAL AND NOT matches( val = lv_unit pcre = `[0-9A-Z]{1,4}` ).
      APPEND |fiscal_unit: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_action IS NOT INITIAL AND lv_action <> 'CREATE'.
      APPEND |action: só CREATE é permitido.| TO lt_err.
    ENDIF.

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

    " Regras de banco: só com a linha íntegra (ORG-VAL-009, 018, 020 e 057)
    IF lt_err IS INITIAL.
      lv_comp4  = lv_comp.
      lv_plant4 = lv_plant.
      DATA(lt_parents) = get_parents( lv_cnpj ).
      IF lt_parents IS INITIAL.
        APPEND |CNPJ não cadastrado: cadastre antes o CNPJ.| TO lt_err.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          APPEND |Empresa não cadastrada ou inativa.| TO lt_err.
        ELSEIF lv_plant IS NOT INITIAL.
          SELECT SINGLE @abap_true FROM ztxo_plant
            WHERE plant = @lv_plant4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
          IF sy-subrc <> 0.
            APPEND |Centro não cadastrado ou inativo.| TO lt_err.
          ELSE.
            SELECT SINGLE @abap_true FROM ztxo_plant
              WHERE plant = @lv_plant4 AND company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
            IF sy-subrc <> 0.
              APPEND |Centro não pertence à empresa.| TO lt_err.
            ENDIF.
          ENDIF.
        ENDIF.

        IF lt_err IS INITIAL AND zcl_txo_load_util=>gv_skip_validity = abap_false.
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
            DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
            " Mesmo vínculo já existente no CNPJ
            SELECT COUNT( * )
              FROM ztxo_orgmap
              WHERE cnpj_uuid    =  @lv_parent_uuid
                AND company_code =  @lv_comp4
                AND plant        =  @lv_plant4
                AND status       IN ( 'N', 'V', 'A' )
                AND valid_from   <= @lv_to_eff
                AND ( valid_to = @lv_init OR valid_to >= @lv_from )
              INTO @lv_cnt.
            IF lv_cnt > 0.
              APPEND |Vínculo já existe na vigência.| TO lt_err.
            ELSEIF lv_plant IS NOT INITIAL.
              " O mesmo centro em OUTRO CNPJ na mesma vigência (ORG-VAL-057)
              SELECT COUNT( * )
                FROM ztxo_orgmap
                WHERE company_code =  @lv_comp4
                  AND plant        =  @lv_plant4
                  AND cnpj_uuid    <> @lv_parent_uuid
                  AND status       IN ( 'N', 'V', 'A' )
                  AND valid_from   <= @lv_to_eff
                  AND ( valid_to = @lv_init OR valid_to >= @lv_from )
                INTO @lv_cnt.
              IF lv_cnt > 0.
                APPEND |Centro já vinculado a outro CNPJ na vigência.| TO lt_err.
              ENDIF.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'         iv_val = lv_cnpj  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'company_code' iv_val = lv_comp  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'plant'        iv_val = lv_plant CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'fiscal_unit'  iv_val = lv_unit  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'business_place' iv_val = lv_bp CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'source_system'  iv_val = lv_srcsys CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'   iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'     iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_cnpj }\|{ lv_comp }\|{ lv_plant }|.
    rs_result-nat_key       = |{ lv_cnpj }\|{ lv_comp }\|{ lv_plant }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
    rs_result-valid_from    = lv_from.
    rs_result-valid_to      = lv_to.

    IF lt_err IS NOT INITIAL.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ELSE.
      rs_result-status = 'VA'.
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj\_OrgMap.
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
                                             CompanyCode = ls_p-company_code
                                             Plant       = ls_p-plant
                                             FiscalUnit  = ls_p-fiscal_unit
                                              BusinessPlace = ls_p-business_place
                                              SourceSystem  = ls_p-source_system
                                             ValidFrom   = lv_from
                                             ValidTo     = lv_to ) ) ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj
        ENTITY Cnpj
          CREATE BY \_OrgMap
            FIELDS ( CompanyCode Plant FiscalUnit BusinessPlace SourceSystem ValidFrom ValidTo )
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
        ASSIGN ls_mapped-orgmap[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
        IF sy-subrc = 0 AND NOT line_exists( ls_failed-orgmap[ KEY cid %cid = lv_cid ] ).
          ls_out-ok          = abap_true.
          ls_out-target_uuid = <ls_map>-MapUuid.
        ELSE.
          ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o vínculo (regra do BO ou CNPJ em edição).` ).
        ENDIF.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

