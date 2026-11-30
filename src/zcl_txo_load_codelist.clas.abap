CLASS zcl_txo_load_codelist DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             list_name   TYPE string,
             code        TYPE string,
             description TYPE string,
             sort_no     TYPE string,
             parent_code TYPE string,
             is_active   TYPE string,
           END OF ty_payload.
ENDCLASS.



CLASS ZCL_TXO_LOAD_CODELIST IMPLEMENTATION.


  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'CODELIST'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    rt_cols = VALUE #(
      ( name = 'list_name'   required = abap_true )
      ( name = 'code'        required = abap_true )
      ( name = 'description' required = abap_true )
      ( name = 'sort_no'     required = abap_false )
      ( name = 'parent_code' required = abap_false )
      ( name = 'is_active'   required = abap_false )
      ( name = 'action'      required = abap_false ) ).
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    " Grava por EML no MESMO BO da tela (ZR_TXO_CODELIST): lista em maiúsculas,
    " ativo por padrão e a chave única valem também para a carga.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_codelist.
    DATA ls_p      TYPE ty_payload.
    DATA lv_sort   TYPE i.
    DATA ls_out    TYPE zif_txo_load_entity=>ty_commit_out.

    LOOP AT it_rows INTO DATA(ls_in).
      CLEAR: ls_p, lv_sort.
      xco_cp_json=>data->from_string( ls_in-payload_json )->write_to( REF #( ls_p ) ).
      IF ls_p-sort_no IS NOT INITIAL.
        lv_sort = CONV i( ls_p-sort_no ).
      ENDIF.
      APPEND VALUE #( %is_draft = if_abap_behv=>mk-off %cid        = |ROW{ ls_in-row_no }|
                      ListName    = ls_p-list_name
                      Code        = ls_p-code
                      Description = ls_p-description
                      SortNo      = lv_sort
                      ParentCode  = ls_p-parent_code
                      IsActive    = ls_p-is_active ) TO lt_create.
    ENDLOOP.

    CHECK lt_create IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_codelist
      ENTITY CodeList
        CREATE FIELDS ( ListName Code Description SortNo ParentCode IsActive )
        WITH lt_create
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-codelist[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-codelist[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-ClUuid.
      ELSE.
        ls_out-text = `Falha ao criar o item da lista (regra do BO).`.
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err    TYPE string_table.
    DATA lv_cnt    TYPE i.
    DATA lv_list30 TYPE c LENGTH 30.
    DATA lv_code30 TYPE c LENGTH 30.

    DATA(lv_list)   = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'list_name' ) ).
    DATA(lv_code)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'code' ).
    DATA(lv_desc)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'description' ).
    DATA(lv_sort)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'sort_no' ).
    DATA(lv_parent) = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'parent_code' ).
    DATA(lv_active) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'is_active' ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).

    IF lv_list IS INITIAL.
      APPEND |list_name é obrigatório.| TO lt_err.
    ELSEIF NOT matches( val = lv_list pcre = `[A-Z0-9_]{1,30}` ).
      APPEND |list_name: use A-Z, 0-9 e _ (até 30).| TO lt_err.
    ENDIF.

    IF lv_code IS INITIAL.
      APPEND |code é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_code ) > 30.
      APPEND |code excede 30 caracteres.| TO lt_err.
    ENDIF.

    IF lv_desc IS INITIAL.
      APPEND |description é obrigatório.| TO lt_err.
    ELSEIF strlen( lv_desc ) > 200.
      APPEND |description excede 200 caracteres.| TO lt_err.
    ENDIF.

    IF lv_sort IS NOT INITIAL AND NOT matches( val = lv_sort pcre = `\d{1,9}` ).
      APPEND |sort_no: informe um número inteiro.| TO lt_err.
    ENDIF.

    IF strlen( lv_parent ) > 30.
      APPEND |parent_code excede 30 caracteres.| TO lt_err.
    ENDIF.

    IF lv_active IS NOT INITIAL AND lv_active <> 'X'.
      APPEND |is_active: use X ou deixe vazio.| TO lt_err.
    ENDIF.

    IF lv_action IS NOT INITIAL AND lv_action <> 'CREATE'.
      APPEND |action: só CREATE é permitido.| TO lt_err.
    ENDIF.

    " Já existe no destino? (a carga só cria)
    IF lt_err IS INITIAL.
      lv_list30 = lv_list.
      lv_code30 = lv_code.
      SELECT COUNT( * )
        FROM ztxo_codelist
        WHERE list_name = @lv_list30
          AND code      = @lv_code30
        INTO @lv_cnt.
      IF lv_cnt > 0.
        APPEND |Código já existe nesta lista.| TO lt_err.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'list_name'   iv_val = lv_list   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'code'        iv_val = lv_code   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'description' iv_val = lv_desc   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'sort_no'     iv_val = lv_sort   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'parent_code' iv_val = lv_parent CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'is_active'   iv_val = lv_active CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-nat_key       = |{ lv_list }\|{ lv_code }|.
    rs_result-overlap_group = |{ lv_list }\|{ lv_code }|.

    IF lt_err IS INITIAL.
      rs_result-status = 'VA'.
    ELSE.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
