CLASS zcl_txo_load_glac DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_payload,
             chart_of_accounts TYPE string,
             gl_account        TYPE string,
             gl_name           TYPE string,
             account_group     TYPE string,
             is_blocked        TYPE string,
             valid_from        TYPE string,
             valid_to          TYPE string,
           END OF ty_payload.
ENDCLASS.


CLASS zcl_txo_load_glac IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'GLAC'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'chart_of_accounts' required = abap_true )
      ( name = 'gl_account'        required = abap_true )
      ( name = 'gl_name'           required = abap_true )
      ( name = 'account_group'     required = abap_false )
      ( name = 'is_blocked'        required = abap_false )
      ( name = 'valid_from'        required = abap_true )
      ( name = 'valid_to'          required = abap_false )
      ( name = 'action'            required = abap_false ) ).
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err    TYPE string_table.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_st_f   TYPE c LENGTH 1.
    DATA lv_st_t   TYPE c LENGTH 1.
    DATA lv_init   TYPE d.
    DATA lv_cnt    TYPE i.
    DATA lv_chart4 TYPE c LENGTH 4.
    DATA lv_acc10  TYPE c LENGTH 10.

    DATA(lv_chart)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'chart_of_accounts' ) ) ).
    DATA(lv_acc)    = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'gl_account' ) ) ).
    DATA(lv_name)   = condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'gl_name' ) ).
    DATA(lv_grp)    = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'account_group' ) ) ).
    DATA(lv_blk)    = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'is_blocked' ) ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " ORG-VAL-054
    IF NOT matches( val = lv_chart pcre = `[0-9A-Z]{1,4}` ).
      APPEND |chart_of_accounts: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF NOT matches( val = lv_acc pcre = `[0-9A-Z]{1,10}` ).
      APPEND |gl_account: até 10 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_name IS INITIAL.
      APPEND |gl_name é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_name ) > 40.
      APPEND |gl_name excede 40 caracteres.| TO lt_err.
    ENDIF.
    IF lv_grp IS NOT INITIAL AND NOT matches( val = lv_grp pcre = `[0-9A-Z]{1,4}` ).
      APPEND |account_group: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_blk IS NOT INITIAL AND lv_blk <> 'X'.
      APPEND |is_blocked: use X ou deixe vazio.| TO lt_err.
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

    IF lt_err IS INITIAL AND zcl_txo_load_util=>gv_skip_validity = abap_false.
      lv_chart4 = lv_chart.
      lv_acc10  = lv_acc.
      DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
      SELECT COUNT( * )
        FROM ztxo_glac
        WHERE chart_of_accounts =  @lv_chart4
          AND gl_account        =  @lv_acc10
          AND status            IN ( 'A', 'N', 'V' )
          AND valid_from        <= @lv_to_eff
          AND ( valid_to = @lv_init OR valid_to >= @lv_from )
        INTO @lv_cnt.
      IF lv_cnt > 0.
        APPEND |Conta já cadastrada na vigência.| TO lt_err.
      ENDIF.
    ENDIF.

    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'chart_of_accounts' iv_val = lv_chart CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'gl_account'        iv_val = lv_acc   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'gl_name'           iv_val = lv_name  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'account_group'     iv_val = lv_grp   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'is_blocked'        iv_val = lv_blk   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'        iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'          iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_chart }\|{ lv_acc }|.
    rs_result-nat_key       = |{ lv_chart }\|{ lv_acc }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_glac.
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
                      ChartOfAccounts = ls_p-chart_of_accounts
                      GlAccount       = ls_p-gl_account
                      GlName          = ls_p-gl_name
                      AccountGroup    = ls_p-account_group
                      IsBlocked       = ls_p-is_blocked
                      ValidFrom       = lv_from
                      ValidTo         = lv_to ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_glac
        ENTITY Glac
          CREATE FIELDS ( ChartOfAccounts GlAccount GlName AccountGroup IsBlocked ValidFrom ValidTo )
          WITH lt_create
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).
    ENDIF.

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-glac[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-glac[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-GlacUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar a conta (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

