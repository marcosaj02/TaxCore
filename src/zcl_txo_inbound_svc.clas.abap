CLASS zcl_txo_inbound_svc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             http_code     TYPE i,
             response_json TYPE string,
           END OF ty_result.

    " Contrato: {"entityType":"COMP","records":[{"company_code":"1000", ...}, ...]}
    " Todos os valores são texto; os nomes dos campos são os das colunas dos modelos de carga.
    " Cada registro passa pela MESMA validação e gravação da carga em massa; o erro de um
    " registro não aborta os demais. A trilha de auditoria sai com origem PUSH.
    CLASS-METHODS process
      IMPORTING iv_key           TYPE string
                iv_source        TYPE string
                iv_body          TYPE string
                iv_hash          TYPE string
      RETURNING VALUE(rs_result) TYPE ty_result.

    CLASS-METHODS sha256_hex
      IMPORTING iv_text       TYPE string
      RETURNING VALUE(rv_hex) TYPE string.

  PRIVATE SECTION.
    CONSTANTS gc_max_records TYPE i VALUE 1000.

    " Superconjunto das colunas de todos os modelos de carga (todas em texto)
    TYPES: BEGIN OF ty_rec,
             root_cnpj         TYPE string,
             group_name        TYPE string,
             description       TYPE string,
             profile_type      TYPE string,
             cnpj              TYPE string,
             legal_name        TYPE string,
             trade_name        TYPE string,
             uf                TYPE string,
             municipality_code TYPE string,
             cnae_main         TYPE string,
             legal_nature      TYPE string,
             tax_regime        TYPE string,
             fiscal_email      TYPE string,
             state_reg         TYPE string,
             is_exempt         TYPE string,
             fiscal_profile    TYPE string,
             municipal_reg     TYPE string,
             addr_type         TYPE string,
             country           TYPE string,
             city              TYPE string,
             district          TYPE string,
             street            TYPE string,
             house_no          TYPE string,
             complement        TYPE string,
             postal_code       TYPE string,
             person_name       TYPE string,
             cpf               TYPE string,
             role_code         TYPE string,
             email             TYPE string,
             phone             TYPE string,
             is_primary        TYPE string,
             scope_type        TYPE string,
             scope_key         TYPE string,
             param_code        TYPE string,
             param_value       TYPE string,
             data_type         TYPE string,
             company_code      TYPE string,
             company_name      TYPE string,
             currency          TYPE string,
             chart_of_accounts TYPE string,
             plant             TYPE string,
             plant_name        TYPE string,
             valuation_area    TYPE string,
             controlling_area  TYPE string,
             cost_center       TYPE string,
             cost_center_name  TYPE string,
             profit_center     TYPE string,
             gl_account        TYPE string,
             gl_name           TYPE string,
             account_group     TYPE string,
             is_blocked        TYPE string,
             fiscal_unit       TYPE string,
             ledger            TYPE string,
             list_name         TYPE string,
             code              TYPE string,
             sort_no           TYPE string,
             parent_code       TYPE string,
             is_active         TYPE string,
             valid_from        TYPE string,
             valid_to          TYPE string,
             action            TYPE string,
           END OF ty_rec,
           ty_recs TYPE STANDARD TABLE OF ty_rec WITH EMPTY KEY,
           BEGIN OF ty_env,
             entitytype TYPE string,
             records    TYPE ty_recs,
           END OF ty_env.

    CLASS-METHODS esc
      IMPORTING iv_s        TYPE string
      RETURNING VALUE(rv_s) TYPE string.

    CLASS-METHODS error_response
      IMPORTING iv_code          TYPE i
                iv_text          TYPE string
      RETURNING VALUE(rs_result) TYPE ty_result.
ENDCLASS.


CLASS zcl_txo_inbound_svc IMPLEMENTATION.

  METHOD esc.
    rv_s = iv_s.
    rv_s = replace( val = rv_s sub = `\` with = `\\` occ = 0 ).
    rv_s = replace( val = rv_s sub = `"` with = `\"` occ = 0 ).
    rv_s = replace( val = rv_s sub = cl_abap_char_utilities=>newline with = ` ` occ = 0 ).
    rv_s = replace( val = rv_s sub = cl_abap_char_utilities=>cr_lf with = ` ` occ = 0 ).
  ENDMETHOD.


  METHOD error_response.
    rs_result-http_code     = iv_code.
    rs_result-response_json = |\{"error":"{ esc( iv_text ) }"\}|.
  ENDMETHOD.


  METHOD sha256_hex.
    TRY.
        cl_abap_message_digest=>calculate_hash_for_char(
          EXPORTING if_algorithm     = 'SHA256'
                    if_data          = iv_text
          IMPORTING ef_hashxstring   = DATA(lx_hash) ).
        rv_hex = |{ lx_hash }|.
      CATCH cx_abap_message_digest.
        CLEAR rv_hex.
    ENDTRY.
  ENDMETHOD.


  METHOD process.
    DATA ls_env   TYPE ty_env.
    DATA lt_cells TYPE zif_txo_load_entity=>ty_cells.
    DATA lv_json  TYPE string.
    DATA lv_msg   TYPE string.
    DATA lv_ok    TYPE abap_boolean.
    DATA lv_key64 TYPE c LENGTH 64.
    DATA lv_ent20 TYPE c LENGTH 20.
    DATA lv_results TYPE string.
    DATA(lv_ok_cnt)  = 0.
    DATA(lv_err_cnt) = 0.

    " 1) Envelope
    TRY.
        xco_cp_json=>data->from_string( iv_body )->write_to( REF #( ls_env ) ).
      CATCH cx_root.
        rs_result = error_response( iv_code = 400 iv_text = `JSON inválido ou campos que não são texto.` ).
        RETURN.
    ENDTRY.

    DATA(lv_entity) = to_upper( condense( ls_env-entitytype ) ).
    DATA(lo_adapter) = zcl_txo_load_validator=>adapter_for( lv_entity ).
    IF lo_adapter IS NOT BOUND.
      rs_result = error_response( iv_code = 422 iv_text = |entityType desconhecido: { lv_entity }.| ).
      RETURN.
    ENDIF.
    IF ls_env-records IS INITIAL.
      rs_result = error_response( iv_code = 400 iv_text = `records vazio.` ).
      RETURN.
    ENDIF.
    IF lines( ls_env-records ) > gc_max_records.
      rs_result = error_response( iv_code = 413 iv_text = |No máximo { gc_max_records } registros por chamada.| ).
      RETURN.
    ENDIF.

    " 2) Idempotência: mesma chave + mesmo conteúdo devolve a resposta guardada
    lv_key64 = iv_key.
    lv_ent20 = lv_entity.
    DATA(lv_hash) = COND string( WHEN iv_hash IS NOT INITIAL THEN iv_hash ELSE sha256_hex( iv_body ) ).
    SELECT SINGLE payload_hash, response_json
      FROM ztxo_inglog
      WHERE idempotency_key = @lv_key64
        AND entity_type     = @lv_ent20
      INTO @DATA(ls_prev).
    IF sy-subrc = 0.
      IF ls_prev-payload_hash = lv_hash.
        rs_result-http_code     = 200.
        rs_result-response_json = ls_prev-response_json.
      ELSE.
        rs_result = error_response( iv_code = 422 iv_text = `Chave de idempotência já usada com outro conteúdo.` ).
      ENDIF.
      RETURN.
    ENDIF.

    " 3) Registro a registro: valida como na carga e grava com a mesma EML; commit por registro
    zcl_txo_audit=>gv_source = 'PUSH'.
    DATA(lt_cols) = lo_adapter->get_columns( ).

    LOOP AT ls_env-records ASSIGNING FIELD-SYMBOL(<rec>).
      DATA(lv_row) = sy-tabix.
      CLEAR: lt_cells, lv_msg, lv_ok.

      LOOP AT lt_cols INTO DATA(ls_col).
        ASSIGN COMPONENT ls_col-name OF STRUCTURE <rec> TO FIELD-SYMBOL(<val>).
        IF sy-subrc = 0.
          APPEND VALUE #( col = ls_col-name val = <val> ) TO lt_cells.
        ENDIF.
      ENDLOOP.

      DATA(ls_v) = lo_adapter->validate_row( lt_cells ).
      IF ls_v-status = 'ER'.
        lv_msg = condense( CONV string( ls_v-text ) ).
      ELSE.
        lv_json = ``.
        LOOP AT ls_v-cells INTO DATA(ls_cell).
          IF lv_json IS NOT INITIAL.
            lv_json = lv_json && `,`.
          ENDIF.
          lv_json = lv_json && |"{ esc( ls_cell-col ) }":"{ esc( ls_cell-val ) }"|.
        ENDLOOP.
        lv_json = |\{{ lv_json }\}|.

        DATA(lt_out) = lo_adapter->create_rows( VALUE #( ( row_no = lv_row payload_json = lv_json ) ) ).
        IF lt_out IS INITIAL OR lt_out[ 1 ]-ok = abap_false.
          ROLLBACK ENTITIES.
          lv_msg = COND #( WHEN lt_out IS NOT INITIAL AND lt_out[ 1 ]-text IS NOT INITIAL
                           THEN condense( CONV string( lt_out[ 1 ]-text ) )
                           ELSE `Rejeitado pelas regras do cadastro.` ).
        ELSE.
          COMMIT ENTITIES RESPONSES FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
          IF ls_failed IS NOT INITIAL.
            ROLLBACK ENTITIES.
            lv_msg = `Rejeitado pelas regras do cadastro.`.
          ELSE.
            lv_ok = abap_true.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_ok = abap_true.
        lv_ok_cnt = lv_ok_cnt + 1.
      ELSE.
        lv_err_cnt = lv_err_cnt + 1.
      ENDIF.
      IF lv_results IS NOT INITIAL.
        lv_results = lv_results && `,`.
      ENDIF.
      lv_results = lv_results && |\{"row":{ lv_row },"status":"{ COND string( WHEN lv_ok = abap_true THEN `OK` ELSE `ERROR` ) }","message":"{ esc( lv_msg ) }"\}|.
    ENDLOOP.

    " 4) Resposta e registro da chamada (idempotência)
    rs_result-http_code     = 200.
    rs_result-response_json = |\{"entityType":"{ lv_entity }","received":{ lines( ls_env-records ) },"ok":{ lv_ok_cnt },"errors":{ lv_err_cnt },"results":[{ lv_results }]\}|.

    DATA ls_log TYPE ztxo_inglog.
    TRY.
        ls_log-inglog_uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    ls_log-client          = sy-mandt.
    ls_log-idempotency_key = lv_key64.
    ls_log-entity_type     = lv_ent20.
    ls_log-source_system   = iv_source.
    ls_log-payload_hash    = lv_hash.
    ls_log-records_cnt     = lines( ls_env-records ).
    ls_log-ok_cnt          = lv_ok_cnt.
    ls_log-err_cnt         = lv_err_cnt.
    ls_log-http_code       = 200.
    ls_log-response_json   = rs_result-response_json.
    ls_log-received_at     = utclong_current( ).
    ls_log-received_by     = sy-uname.
    INSERT ztxo_inglog FROM @ls_log.
    COMMIT WORK.
  ENDMETHOD.

ENDCLASS.

