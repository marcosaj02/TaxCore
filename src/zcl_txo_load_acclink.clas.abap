CLASS zcl_txo_load_acclink DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_payload,
             cnpj              TYPE string,
             company_code      TYPE string,
             controlling_area  TYPE string,
             cost_center       TYPE string,
             ledger            TYPE string,
             chart_of_accounts TYPE string,
             currency          TYPE string,
             valuation_area    TYPE string,
             valid_from        TYPE string,
             valid_to          TYPE string,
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


CLASS zcl_txo_load_acclink IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'ACCLINK'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'cnpj'              required = abap_true )
      ( name = 'company_code'      required = abap_true )
      ( name = 'controlling_area'  required = abap_false )
      ( name = 'cost_center'       required = abap_false )
      ( name = 'ledger'            required = abap_false )
      ( name = 'chart_of_accounts' required = abap_false )
      ( name = 'currency'          required = abap_false )
      ( name = 'valuation_area'    required = abap_false )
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
    DATA lv_area4  TYPE c LENGTH 4.
    DATA lv_cc10   TYPE c LENGTH 10.
    DATA lv_chart4 TYPE c LENGTH 4.
    DATA lv_ledg30 TYPE c LENGTH 30.
    DATA lv_ledg2  TYPE c LENGTH 2.
    DATA lv_cc_cmp TYPE c LENGTH 4.

    DATA(lv_cnpj)   = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_comp)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'company_code' ) ) ).
    DATA(lv_area)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'controlling_area' ) ) ).
    DATA(lv_cctr)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cost_center' ) ) ).
    DATA(lv_ledg)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'ledger' ) ) ).
    DATA(lv_chart)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'chart_of_accounts' ) ) ).
    DATA(lv_curr)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'currency' ) ) ).
    DATA(lv_val)    = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valuation_area' ) ) ).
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
    IF lv_area IS NOT INITIAL AND NOT matches( val = lv_area pcre = `[0-9A-Z]{1,4}` ).
      APPEND |controlling_area: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_cctr IS NOT INITIAL AND NOT matches( val = lv_cctr pcre = `[0-9A-Z]{1,10}` ).
      APPEND |cost_center: até 10 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_ledg IS NOT INITIAL AND NOT matches( val = lv_ledg pcre = `[0-9A-Z]{1,2}` ).
      APPEND |ledger: até 2 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_chart IS NOT INITIAL AND NOT matches( val = lv_chart pcre = `[0-9A-Z]{1,4}` ).
      APPEND |chart_of_accounts: até 4 letras ou números.| TO lt_err.
    ENDIF.
    IF lv_curr IS NOT INITIAL AND NOT matches( val = lv_curr pcre = `[A-Z]{3,5}` ).
      APPEND |currency: informe o código (ex.: BRL).| TO lt_err.
    ENDIF.
    IF lv_val IS NOT INITIAL AND NOT matches( val = lv_val pcre = `[0-9A-Z]{1,4}` ).
      APPEND |valuation_area: até 4 letras ou números.| TO lt_err.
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

    " Regras de banco (ORG-VAL-009, 020 e 058)
    IF lt_err IS INITIAL.
      lv_comp4  = lv_comp.
      lv_area4  = lv_area.
      lv_cc10   = lv_cctr.
      lv_chart4 = lv_chart.
      lv_ledg30 = lv_ledg.
      lv_ledg2  = lv_ledg.
      DATA(lt_parents) = get_parents( lv_cnpj ).
      IF lt_parents IS INITIAL.
        APPEND |CNPJ não cadastrado: cadastre antes o CNPJ.| TO lt_err.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          APPEND |Empresa não cadastrada ou inativa.| TO lt_err.
        ENDIF.

        IF lt_err IS INITIAL AND lv_cctr IS NOT INITIAL.
          IF lv_area IS INITIAL.
            APPEND |controlling_area é obrigatória com centro de custo.| TO lt_err.
          ELSE.
            SELECT company_code FROM ztxo_cctr
              WHERE controlling_area = @lv_area4 AND cost_center = @lv_cc10 AND status IN ( 'A', 'N', 'V' )
              INTO @lv_cc_cmp UP TO 1 ROWS.
            ENDSELECT.
            IF sy-subrc <> 0.
              APPEND |Centro de custo não cadastrado ou inativo.| TO lt_err.
            ELSEIF lv_cc_cmp <> lv_comp4.
              APPEND |Centro de custo não pertence à empresa.| TO lt_err.
            ENDIF.
          ENDIF.
        ENDIF.

        IF lt_err IS INITIAL AND lv_chart IS NOT INITIAL.
          SELECT SINGLE @abap_true FROM ztxo_glac
            WHERE chart_of_accounts = @lv_chart4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
          IF sy-subrc <> 0.
            APPEND |Plano de contas sem contas cadastradas.| TO lt_err.
          ENDIF.
        ENDIF.

        IF lt_err IS INITIAL AND lv_ledg IS NOT INITIAL.
          SELECT SINGLE @abap_true FROM ztxo_codelist
            WHERE list_name = 'LEDGER' AND code = @lv_ledg30 AND is_active = 'X' INTO @lv_ok.
          IF sy-subrc <> 0.
            APPEND |ledger { lv_ledg } fora da lista.| TO lt_err.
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
            SELECT COUNT( * )
              FROM ztxo_acclink
              WHERE cnpj_uuid        =  @lv_parent_uuid
                AND company_code     =  @lv_comp4
                AND controlling_area =  @lv_area4
                AND cost_center      =  @lv_cc10
                AND ledger           =  @lv_ledg2
                AND status           IN ( 'N', 'V', 'A' )
                AND valid_from       <= @lv_to_eff
                AND ( valid_to = @lv_init OR valid_to >= @lv_from )
              INTO @lv_cnt.
            IF lv_cnt > 0.
              APPEND |Vínculo contábil já existe na vigência.| TO lt_err.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'              iv_val = lv_cnpj  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'company_code'      iv_val = lv_comp  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'controlling_area'  iv_val = lv_area  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cost_center'       iv_val = lv_cctr  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'ledger'            iv_val = lv_ledg  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'chart_of_accounts' iv_val = lv_chart CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'currency'          iv_val = lv_curr  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valuation_area'    iv_val = lv_val   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'        iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'          iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_cnpj }\|{ lv_comp }\|{ lv_area }\|{ lv_cctr }\|{ lv_ledg }|.
    rs_result-nat_key       = |{ lv_cnpj }\|{ lv_comp }\|{ lv_area }\|{ lv_cctr }\|{ lv_ledg }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj\_AccLink.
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
                      %target   = VALUE #( ( %cid            = |ROW{ ls_in-row_no }|
                                             %is_draft       = if_abap_behv=>mk-off
                                             CompanyCode     = ls_p-company_code
                                             ControllingArea = ls_p-controlling_area
                                             CostCenter      = ls_p-cost_center
                                             Ledger          = ls_p-ledger
                                             ChartOfAccounts = ls_p-chart_of_accounts
                                             Currency        = ls_p-currency
                                             ValuationArea   = ls_p-valuation_area
                                             ValidFrom       = lv_from
                                             ValidTo         = lv_to ) ) ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj
        ENTITY Cnpj
          CREATE BY \_AccLink
            FIELDS ( CompanyCode ControllingArea CostCenter Ledger ChartOfAccounts Currency ValuationArea ValidFrom ValidTo )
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
        ASSIGN ls_mapped-acclink[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
        IF sy-subrc = 0 AND NOT line_exists( ls_failed-acclink[ KEY cid %cid = lv_cid ] ).
          ls_out-ok          = abap_true.
          ls_out-target_uuid = <ls_map>-AccUuid.
        ELSE.
          ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o vínculo (regra do BO ou CNPJ em edição).` ).
        ENDIF.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

