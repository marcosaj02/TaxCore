CLASS zcl_txo_load_plant DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    TYPES: BEGIN OF ty_payload,
             plant          TYPE string,
             plant_name     TYPE string,
             company_code   TYPE string,
             valuation_area TYPE string,
             uf             TYPE string,
             valid_from     TYPE string,
             valid_to       TYPE string,
           END OF ty_payload.
ENDCLASS.


CLASS zcl_txo_load_plant IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'PLANT'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'plant'          required = abap_true )
      ( name = 'plant_name'     required = abap_true )
      ( name = 'company_code'   required = abap_true )
      ( name = 'valuation_area' required = abap_false )
      ( name = 'uf'             required = abap_false )
      ( name = 'valid_from'     required = abap_true )
      ( name = 'valid_to'       required = abap_false )
      ( name = 'action'         required = abap_false ) ).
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

    DATA(lv_plant)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'plant' ) ) ).
    DATA(lv_name)   = condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'plant_name' ) ).
    DATA(lv_comp)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'company_code' ) ) ).
    DATA(lv_val)    = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valuation_area' ) ) ).
    DATA(lv_uf)     = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'uf' ) ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " ORG-VAL-052
    IF NOT matches( val = lv_plant pcre = `[0-9A-Z]{1,4}` ).
      APPEND |plant: use até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_name IS INITIAL.
      APPEND |plant_name é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_name ) > 60.
      APPEND |plant_name excede 60 caracteres.| TO lt_err.
    ENDIF.
    IF NOT matches( val = lv_comp pcre = `[0-9A-Z]{1,4}` ).
      APPEND |company_code: use até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_val IS NOT INITIAL AND NOT matches( val = lv_val pcre = `[0-9A-Z]{1,4}` ).
      APPEND |valuation_area: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_uf IS NOT INITIAL AND zcl_txo_region=>is_active_uf( lv_uf ) = abap_false.
      APPEND |uf inválida ou inativa: { lv_uf }.| TO lt_err.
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

    IF lt_err IS INITIAL.
      lv_comp4  = lv_comp.
      lv_plant4 = lv_plant.
      SELECT SINGLE @abap_true FROM ztxo_comp
        WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
      IF sy-subrc <> 0.
        APPEND |Empresa não cadastrada ou inativa.| TO lt_err.
      ELSEIF zcl_txo_load_util=>gv_skip_validity = abap_false.
        DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
        SELECT COUNT( * )
          FROM ztxo_plant
          WHERE company_code =  @lv_comp4
            AND plant        =  @lv_plant4
            AND status       IN ( 'A', 'N', 'V' )
            AND valid_from   <= @lv_to_eff
            AND ( valid_to = @lv_init OR valid_to >= @lv_from )
          INTO @lv_cnt.
        IF lv_cnt > 0.
          APPEND |Centro já cadastrado na vigência.| TO lt_err.
        ENDIF.
      ENDIF.
    ENDIF.

    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'plant'          iv_val = lv_plant CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'plant_name'     iv_val = lv_name  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'company_code'   iv_val = lv_comp  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valuation_area' iv_val = lv_val   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'uf'             iv_val = lv_uf    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'     iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'       iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_comp }\|{ lv_plant }|.
    rs_result-nat_key       = |{ lv_comp }\|{ lv_plant }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_plant.
    DATA ls_p      TYPE ty_payload.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_state  TYPE c LENGTH 1.
    DATA ls_out    TYPE zif_txo_load_entity=>ty_commit_out.

    LOOP AT it_rows INTO DATA(ls_in).
      CLEAR ls_p.
      xco_cp_json=>data->from_string( ls_in-payload_json )->write_to( REF #( ls_p ) ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_from IMPORTING ev_date = lv_from ev_state = lv_state ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_to   IMPORTING ev_date = lv_to   ev_state = lv_state ).
      APPEND VALUE #( %is_draft = if_abap_behv=>mk-off %cid          = |ROW{ ls_in-row_no }|
                      Plant         = ls_p-plant
                      PlantName     = ls_p-plant_name
                      CompanyCode   = ls_p-company_code
                      ValuationArea = ls_p-valuation_area
                      Uf            = ls_p-uf
                      ValidFrom     = lv_from
                      ValidTo       = lv_to ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_plant
        ENTITY Plant
          CREATE FIELDS ( Plant PlantName CompanyCode ValuationArea Uf ValidFrom ValidTo )
          WITH lt_create
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).
    ENDIF.

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-plant[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-plant[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-PlantUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o centro (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

