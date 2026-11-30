CLASS zcl_txo_http_inbound DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_service_extension.
ENDCLASS.


CLASS zcl_txo_http_inbound IMPLEMENTATION.

  METHOD if_http_service_extension~handle_request.
    " Entrada por push: POST com os cabeçalhos X-Idempotency-Key e X-Source-System.
    " A regra fica em ZCL_TXO_INBOUND_SVC (testável sem HTTP).
    IF request->get_method( ) <> 'POST'.
      response->set_status( i_code = 405 ).
      RETURN.
    ENDIF.

    DATA(lv_key)    = request->get_header_field( 'X-Idempotency-Key' ).
    DATA(lv_source) = request->get_header_field( 'X-Source-System' ).
    IF lv_key IS INITIAL OR lv_source IS INITIAL OR strlen( lv_key ) > 64.
      response->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
      response->set_text( `{"error":"Informe X-Idempotency-Key (até 64 caracteres) e X-Source-System."}` ).
      response->set_status( i_code = 400 ).
      RETURN.
    ENDIF.

    " Função sensível INGEST (liberada enquanto AUTH_ENFORCE estiver desligado)
    IF zcl_txo_auth=>check_func( iv_func = 'INGEST' iv_actvt = '01' ) = abap_false.
      response->set_status( i_code = 403 ).
      RETURN.
    ENDIF.

    TRY.
        DATA(lv_body) = request->get_text( ).
        DATA(ls_result) = zcl_txo_inbound_svc=>process( iv_key    = CONV #( lv_key )
                                                        iv_source = CONV #( lv_source )
                                                        iv_body   = lv_body
                                                        iv_hash   = zcl_txo_inbound_svc=>sha256_hex( lv_body ) ).
        response->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
        response->set_text( ls_result-response_json ).
        response->set_status( i_code = ls_result-http_code ).
      CATCH cx_root.
        response->set_status( i_code = 500 ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.

