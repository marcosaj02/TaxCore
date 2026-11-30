CLASS zcl_txo_load_root DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             root_cnpj    TYPE string,
             group_name   TYPE string,
             description  TYPE string,
             profile_type TYPE string,
             valid_from   TYPE string,
             valid_to     TYPE string,
           END OF ty_payload.
ENDCLASS.



CLASS ZCL_TXO_LOAD_ROOT IMPLEMENTATION.


  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'ROOT'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " Obrigatórias conforme o BO atual (decisão do projeto): raiz, grupo e início.
    rt_cols = VALUE #(
      ( name = 'root_cnpj'    required = abap_true )
      ( name = 'group_name'   required = abap_true )
      ( name = 'description'  required = abap_true )
      ( name = 'profile_type' required = abap_true )
      ( name = 'valid_from'   required = abap_true )
      ( name = 'valid_to'     required = abap_false )
      ( name = 'action'       required = abap_false ) ).
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    " Grava por EML no MESMO BO da tela (ZR_TXO_ROOT): as validações e determinações
    " da tela valem também para a carga. O status inicial N vem da determination.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_root.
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
      APPEND VALUE #( %cid        = |ROW{ ls_in-row_no }|
                      %is_draft   = if_abap_behv=>mk-off
                      RootCnpj    = ls_p-root_cnpj
                      GroupName   = ls_p-group_name
                      Description = ls_p-description
                      ProfileType = ls_p-profile_type
                      ValidFrom   = lv_from
                      ValidTo     = lv_to ) TO lt_create.
    ENDLOOP.

    CHECK lt_create IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_root
      ENTITY Root
        CREATE FIELDS ( RootCnpj GroupName Description ProfileType ValidFrom ValidTo )
        WITH lt_create
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-root[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-root[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-RootUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar a raiz (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err   TYPE string_table.
    DATA lv_from  TYPE d.
    DATA lv_to    TYPE d.
    DATA lv_st_f  TYPE c LENGTH 1.
    DATA lv_st_t  TYPE c LENGTH 1.
    DATA lv_root8 TYPE c LENGTH 8.
    DATA lv_init  TYPE d.
    DATA lv_cnt   TYPE i.

    DATA(lv_root)    = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'root_cnpj' ) ).
    DATA(lv_group)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'group_name' ).
    DATA(lv_descr)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'description' ).
    DATA(lv_profile) = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'profile_type' ).
    DATA(lv_action)  = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " Obrigatórios
    IF lv_root IS INITIAL.
      APPEND |root_cnpj é obrigatório.| TO lt_err.
    ELSEIF NOT matches( val = lv_root pcre = `[0-9A-Z]{8}` ).
      APPEND |root_cnpj: informe 8 caracteres A-Z/0-9.| TO lt_err.
    ENDIF.
    IF lv_group IS INITIAL.
      APPEND |group_name é obrigatório.| TO lt_err.
    ENDIF.
    IF lv_descr IS INITIAL.
      APPEND |description é obrigatório.| TO lt_err.
    ENDIF.
    IF lv_profile IS INITIAL.
      APPEND |profile_type é obrigatório.| TO lt_err.
    ENDIF.

    " Tamanhos
    IF strlen( lv_group ) > 120.
      APPEND |group_name excede 120 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_descr ) > 255.
      APPEND |description excede 255 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_profile ) > 20.
      APPEND |profile_type excede 20 caracteres.| TO lt_err.
    ENDIF.

    " A carga só cria registros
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

    " Já existe no destino? (só consulta o banco se a linha está íntegra)
    IF lt_err IS INITIAL.
      lv_root8 = lv_root.
      DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
      SELECT COUNT( * )
        FROM ztxo_root
        WHERE root_cnpj  =  @lv_root8
          AND status     IN ( 'N', 'V', 'A' )
          AND valid_from <= @lv_to_eff
          AND ( valid_to = @lv_init OR valid_to >= @lv_from )
        INTO @lv_cnt.
      IF lv_cnt > 0 AND zcl_txo_load_util=>gv_skip_validity = abap_false.
        APPEND |Raiz já existe com vigência sobreposta.| TO lt_err.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'root_cnpj'    iv_val = lv_root    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'group_name'   iv_val = lv_group   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'description'  iv_val = lv_descr   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'profile_type' iv_val = lv_profile CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'   iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'     iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-nat_key       = |{ lv_root }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
    rs_result-overlap_group = lv_root.
    rs_result-valid_from    = lv_from.
    rs_result-valid_to      = lv_to.

    IF lt_err IS INITIAL.
      rs_result-status = 'VA'.
    ELSE.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
