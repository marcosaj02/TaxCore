CLASS zcl_txo_load_param DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             scope_type  TYPE string,
             scope_key   TYPE string,
             param_code  TYPE string,
             param_value TYPE string,
             data_type   TYPE string,
             valid_from  TYPE string,
             valid_to    TYPE string,
           END OF ty_payload.

    " Chave do escopo sem máscara: ROOT e CNPJ em maiúsculas sem pontuação; IE como CNPJ14/UF.
    CLASS-METHODS normalize_key
      IMPORTING iv_scope      TYPE string
                iv_key        TYPE string
      RETURNING VALUE(rv_key) TYPE string.

    " O escopo existe? Devolve a mensagem de erro (vazia = existe).
    CLASS-METHODS check_scope
      IMPORTING iv_scope       TYPE string
                iv_key         TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    " O valor respeita o tipo de dado? Devolve a mensagem de erro (vazia = ok).
    CLASS-METHODS check_value
      IMPORTING iv_type        TYPE string
                iv_value       TYPE string
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.


CLASS zcl_txo_load_param IMPLEMENTATION.

  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'PARAM'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " scope_key só é obrigatório fora do escopo GLOBAL: a regra é conferida por linha.
    rt_cols = VALUE #(
      ( name = 'scope_type'  required = abap_true )
      ( name = 'scope_key'   required = abap_false )
      ( name = 'param_code'  required = abap_true )
      ( name = 'param_value' required = abap_true )
      ( name = 'data_type'   required = abap_true )
      ( name = 'valid_from'  required = abap_true )
      ( name = 'valid_to'    required = abap_false )
      ( name = 'action'      required = abap_false ) ).
  ENDMETHOD.


  METHOD normalize_key.
    DATA(lv_k) = to_upper( condense( iv_key ) ).
    CASE iv_scope.
      WHEN 'ROOT' OR 'CNPJ'.
        rv_key = zcl_txo_cnpj=>normalize( lv_k ).
      WHEN 'IE'.
        IF matches( val = lv_k pcre = `.*/[A-Z]{2}` ).
          DATA(lv_pos) = strlen( lv_k ) - 3.
          rv_key = zcl_txo_cnpj=>normalize( substring( val = lv_k off = 0 len = lv_pos ) )
                   && `/` && substring( val = lv_k off = lv_pos + 1 len = 2 ).
        ELSE.
          rv_key = lv_k.
        ENDIF.
      WHEN OTHERS.
        rv_key = replace( val = lv_k pcre = `\s` with = `` occ = 0 ).
    ENDCASE.
  ENDMETHOD.


  METHOD check_scope.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_root8  TYPE c LENGTH 8.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    DATA lv_uf2    TYPE c LENGTH 2.

    CASE iv_scope.
      WHEN 'GLOBAL'.
        IF iv_key IS NOT INITIAL.
          rv_text = |Escopo GLOBAL não usa scope_key.|.
        ENDIF.
      WHEN 'ROOT'.
        IF NOT matches( val = iv_key pcre = `[0-9A-Z]{8}` ).
          rv_text = |scope_key da raiz: 8 caracteres.|.
        ELSE.
          lv_root8 = iv_key.
          SELECT SINGLE @abap_true FROM ztxo_root
            WHERE root_cnpj = @lv_root8 AND status IN ( 'N', 'V', 'A' ) INTO @lv_ok.
          IF sy-subrc <> 0.
            rv_text = |Raiz não cadastrada.|.
          ENDIF.
        ENDIF.
      WHEN 'CNPJ'.
        IF zcl_txo_cnpj=>is_valid( iv_key ) = abap_false.
          rv_text = |scope_key do CNPJ inválida.|.
        ELSE.
          lv_cnpj14 = iv_key.
          SELECT SINGLE @abap_true FROM ztxo_cnpj
            WHERE cnpj = @lv_cnpj14 AND status IN ( 'N', 'V', 'A' ) INTO @lv_ok.
          IF sy-subrc <> 0.
            rv_text = |CNPJ não cadastrado.|.
          ENDIF.
        ENDIF.
      WHEN 'IE'.
        IF NOT matches( val = iv_key pcre = `[0-9A-Z]{14}/[A-Z]{2}` ).
          rv_text = |scope_key da IE: use CNPJ14/UF.|.
        ELSE.
          lv_cnpj14 = substring( val = iv_key off = 0 len = 14 ).
          lv_uf2    = substring( val = iv_key off = 15 len = 2 ).
          SELECT SINGLE @abap_true
            FROM ztxo_ie AS i
            INNER JOIN ztxo_cnpj AS c ON i~cnpj_uuid = c~cnpj_uuid
            WHERE c~cnpj = @lv_cnpj14 AND i~uf = @lv_uf2 AND i~status IN ( 'N', 'V', 'A' )
            INTO @lv_ok.
          IF sy-subrc <> 0.
            rv_text = |IE não cadastrada.|.
          ENDIF.
        ENDIF.
      WHEN OTHERS.
        rv_text = |scope_type: use GLOBAL, ROOT, CNPJ ou IE.|.
    ENDCASE.
  ENDMETHOD.


  METHOD check_value.
    DATA lv_date  TYPE d.
    DATA lv_state TYPE c LENGTH 1.
    CASE iv_type.
      WHEN 'S'.
        IF iv_value IS INITIAL.
          rv_text = |param_value é obrigatório.|.
        ENDIF.
      WHEN 'N'.
        IF NOT matches( val = iv_value pcre = `-?\d+([.,]\d+)?` ).
          rv_text = |Valor não respeita o tipo N (número).|.
        ENDIF.
      WHEN 'B'.
        IF to_upper( iv_value ) <> 'TRUE' AND to_upper( iv_value ) <> 'FALSE'.
          rv_text = |Valor não respeita o tipo B (TRUE/FALSE).|.
        ENDIF.
      WHEN 'D'.
        zcl_txo_load_util=>parse_date( EXPORTING iv_text = iv_value IMPORTING ev_date = lv_date ev_state = lv_state ).
        IF lv_state <> 'O'.
          rv_text = |Valor não respeita o tipo D (data).|.
        ENDIF.
      WHEN OTHERS.
        rv_text = |data_type: use S, N, B ou D.|.
    ENDCASE.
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
    DATA lv_code30 TYPE c LENGTH 30.
    DATA lv_scope10 TYPE c LENGTH 10.
    DATA lv_skey40  TYPE c LENGTH 40.
    DATA lv_pcode40 TYPE c LENGTH 40.

    DATA(lv_scope)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'scope_type' ) ) ).
    DATA(lv_key)    = normalize_key( iv_scope = lv_scope iv_key = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'scope_key' ) ).
    DATA(lv_code)   = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'param_code' ) ) ).
    DATA(lv_value)  = condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'param_value' ) ).
    DATA(lv_dtype)  = to_upper( condense( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'data_type' ) ) ).
    DATA(lv_action) = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)  = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " Escopo (ORG-VAL-032)
    IF lv_scope IS INITIAL.
      APPEND |scope_type é obrigatório.| TO lt_err.
    ELSE.
      DATA(lv_scope_err) = check_scope( iv_scope = lv_scope iv_key = lv_key ).
      IF lv_scope_err IS NOT INITIAL.
        APPEND lv_scope_err TO lt_err.
      ENDIF.
    ENDIF.

    " Código do parâmetro (ORG-VAL-031)
    IF lv_code IS INITIAL.
      APPEND |param_code é obrigatório.| TO lt_err.
    ELSE.
      lv_code30 = lv_code.
      SELECT SINGLE @abap_true FROM ztxo_codelist
        WHERE list_name = 'PARAM_CODE' AND code = @lv_code30 AND is_active = 'X' INTO @lv_ok.
      IF sy-subrc <> 0.
        APPEND |param_code { lv_code } fora da lista.| TO lt_err.
      ENDIF.
    ENDIF.

    " Tipo de dado e valor (ORG-VAL-033)
    IF lv_dtype IS INITIAL.
      APPEND |data_type é obrigatório.| TO lt_err.
    ELSEIF lv_value IS INITIAL.
      APPEND |param_value é obrigatório.| TO lt_err.
    ELSE.
      DATA(lv_value_err) = check_value( iv_type = lv_dtype iv_value = lv_value ).
      IF lv_value_err IS NOT INITIAL.
        APPEND lv_value_err TO lt_err.
      ENDIF.
    ENDIF.
    IF strlen( lv_value ) > 255.
      APPEND |param_value excede 255 caracteres.| TO lt_err.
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

    " Sobreposição com o que já está gravado (ORG-VAL-034), só com a linha íntegra
    IF lt_err IS INITIAL AND zcl_txo_load_util=>gv_skip_validity = abap_false.
      lv_scope10 = lv_scope.
      lv_skey40  = lv_key.
      lv_pcode40 = lv_code.
      DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
      SELECT COUNT( * )
        FROM ztxo_param
        WHERE scope_type =  @lv_scope10
          AND scope_key  =  @lv_skey40
          AND param_code =  @lv_pcode40
          AND status     IN ( 'N', 'V', 'A' )
          AND valid_from <= @lv_to_eff
          AND ( valid_to = @lv_init OR valid_to >= @lv_from )
        INTO @lv_cnt.
      IF lv_cnt > 0.
        APPEND |Parâmetro com vigência sobreposta.| TO lt_err.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'scope_type'  iv_val = lv_scope CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'scope_key'   iv_val = lv_key   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'param_code'  iv_val = lv_code  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'param_value' iv_val = lv_value CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'data_type'   iv_val = lv_dtype CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'  iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'    iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-overlap_group = |{ lv_scope }\|{ lv_key }\|{ lv_code }|.
    rs_result-nat_key       = |{ lv_scope }\|{ lv_key }\|{ lv_code }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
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
    " Cria o parâmetro por EML (CREATE) no MESMO BO da tela: as validações do BO valem
    " também para a carga.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_param.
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

      APPEND VALUE #( %cid       = |ROW{ ls_in-row_no }|
                      %is_draft  = if_abap_behv=>mk-off
                      ScopeType  = ls_p-scope_type
                      ScopeKey   = ls_p-scope_key
                      ParamCode  = ls_p-param_code
                      ParamValue = ls_p-param_value
                      DataType   = ls_p-data_type
                      ValidFrom  = lv_from
                      ValidTo    = lv_to ) TO lt_create.
    ENDLOOP.

    IF lt_create IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_param
        ENTITY Param
          CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom ValidTo )
          WITH lt_create
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).
    ENDIF.

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.

      ASSIGN ls_mapped-param[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-param[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-ParUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o parâmetro (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

