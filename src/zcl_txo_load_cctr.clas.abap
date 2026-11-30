CLASS zcl_txo_load_cctr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_payload,
             controlling_area TYPE string,
             cost_center      TYPE string,
             cost_center_name TYPE string,
             company_code     TYPE string,
             profit_center    TYPE string,
             valid_from       TYPE string,
             valid_to         TYPE string,
           END OF ty_payload.
ENDCLASS.


CLASS zcl_txo_load_cctr IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'CCTR'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'controlling_area' required = abap_true )
      ( name = 'cost_center'      required = abap_true )
      ( name = 'cost_center_name' required = abap_true )
      ( name = 'company_code'     required = abap_true )
      ( name = 'profit_center'    required = abap_false )
      ( name = 'valid_from'       required = abap_true )
      ( name = 'valid_to'         required = abap_false )
      ( name = 'action'           required = abap_false ) ).
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err   TYPE string_table.
    DATA lv_from  TYPE d.
    DATA lv_to    TYPE d.
    DATA lv_st_f  TYPE c LENGTH 1.
    DATA lv_st_t  TYPE c LENGTH 1.
    DATA lv_init  TYPE d.
    DATA lv_cnt   TYPE i.
    DATA lv_ok    TYPE abap_boolean.
    DATA lv_comp4 TYPE c LENGTH 4.
    DATA lv_area4 TYPE c LENGTH 4.
    DATA lv_cc10  TYPE c LENGTH 10.

    DATA(lv_area)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'controlling_area' ) ) ).
    DATA(lv_cctr)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cost_center' ) ) ).
    DATA(lv_name)   = condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cost_center_name' ) ).
    DATA(lv_comp)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'company_code' ) ) ).
    DATA(lv_profit) = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'profit_center' ) ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " ORG-VAL-053
    IF NOT matches( val = lv_area pcre = `[0-9A-Z]{1,4}` ).
      APPEND |controlling_area: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF NOT matches( val = lv_cctr pcre = `[0-9A-Z]{1,10}` ).
      APPEND |cost_center: até 10 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_name IS INITIAL.
      APPEND |cost_center_name é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_name ) > 40.
      APPEND |cost_center_name excede 40 caracteres.| TO lt_err.
    ENDIF.
    IF NOT matches( val = lv_comp pcre = `[0-9A-Z]{1,4}` ).
      APPEND |company_code: use até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_profit IS NOT INITIAL AND NOT matches( val = lv_profit pcre = `[0-9A-Z]{1,10}` ).
      APPEND |profit_center: até 10 letras ou números.| TO lt_err.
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
      lv_comp4 = lv_comp.
      lv_area4 = lv_area.
      lv_cc10  = lv_cctr.
      SELECT SINGLE @abap_true FROM ztxo_comp
        WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
      IF sy-subrc <> 0.
        APPEND |Empresa não cadastrada ou inativa.| TO lt_err.
      ELSEIF zcl_txo_load_util=>gv_skip_validity = abap_false.
        DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
        SELECT COUNT( * )
          FROM ztxo_cctr
          WHERE controlling_area =  @lv_area4
            AND cost_center      =  @lv_cc10
            AND status           IN ( 'A', 'N', 'V' )
            AND valid_from       <= @lv_to_eff
            AND ( valid_to = @lv_init OR valid_to >= @lv_from )
          INTO @lv_cnt.
        IF lv_cnt > 0.
          APPEND |Centro de custo já cadastrado na vigência.| TO lt_err.
        ENDIF.
      ENDIF.
    ENDIF.

    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'controlling_area' iv_val = lv_area   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cost_center'      iv_val = lv_cctr   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cost_center_name' iv_val = lv_name   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'company_code'     iv_val = lv_comp   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'profit_center'    iv_val = lv_profit CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'       iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'         iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_area }\|{ lv_cctr }|.
    rs_result-nat_key       = |{ lv_area }\|{ lv_cctr }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cctr.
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
      APPEND VALUE #( %is_draft = if_abap_behv=>mk-off %cid            = |ROW{ ls_in-row_no }|
                      ControllingArea = ls_p-controlling_area
                      CostCenter      = ls_p-cost_center
                      CostCenterName  = ls_p-cost_center_name
                      CompanyCode     = ls_p-company_code
                      ProfitCenter    = ls_p-profit_center
                      ValidFrom       = lv_from
                      ValidTo         = lv_to ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cctr
        ENTITY Cctr
          CREATE FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ProfitCenter ValidFrom ValidTo )
          WITH lt_create
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).
    ENDIF.

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-cctr[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-cctr[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-CctrUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o centro de custo (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

