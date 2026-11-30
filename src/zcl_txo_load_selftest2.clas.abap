CLASS zcl_txo_load_selftest2 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS run_csv
      IMPORTING io_out    TYPE REF TO if_oo_adt_classrun_out
                iv_title  TYPE string
                iv_csv    TYPE string
                iv_bom    TYPE abap_boolean DEFAULT abap_false.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST2 IMPLEMENTATION.


  METHOD run_csv.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.

    DATA(lv_bytes) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = iv_csv ).
    IF iv_bom = abap_true.
      lv_bytes = CONV xstring( 'EFBBBF' ) && lv_bytes.
    ENDIF.

    zcl_txo_load_validator=>run( EXPORTING iv_entity_type = 'CNPJ'
                                           iv_file_type   = 'CSV'
                                           iv_content     = lv_bytes
                                 IMPORTING et_items       = lt_items
                                           ev_total       = lv_total
                                           ev_valid       = lv_valid
                                           ev_errors      = lv_errs
                                           ev_error       = lv_error ).

    io_out->write( |=== { iv_title } ===| ).
    IF lv_error IS NOT INITIAL.
      io_out->write( |ARQUIVO REJEITADO: { lv_error }| ).
      RETURN.
    ENDIF.
    io_out->write( |Total: { lv_total } Válidas: { lv_valid } Com erro: { lv_errs }| ).
    LOOP AT lt_items INTO DATA(ls_item).
      io_out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text } {  ls_item-payload_json }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    " Alerta de e-mail (esperado: WN) - separador ponto e vírgula
    run_csv( io_out = out iv_title = `Alerta de e-mail (esperado: linha 2 = WN)`
             iv_csv =
               `cnpj;uf;fiscal_email;valid_from;valid_to` && lv_nl &&
               `44838979000490;SP;sememail;2026-03-01;2026-12-31` ).

    " Separador vírgula, CRLF e BOM do UTF-8 (esperado: linha 2 = VA)
    run_csv( io_out = out iv_title = `Virgula + CRLF + BOM (esperado: linha 2 = VA)`
             iv_bom = abap_true
             iv_csv =
               `cnpj,uf,valid_from,valid_to` && cl_abap_char_utilities=>cr_lf &&
               `44838979000490,SP,01/03/2026,31/12/2026` ).

    " Aspas com ponto e vírgula e aspas escapadas dentro do campo
    run_csv( io_out = out iv_title = `Aspas e escape (esperado: legal_name preservado, linha 2 = VA)`
             iv_csv =
               `cnpj;legal_name;valid_from;valid_to` && lv_nl &&
               `44838979000490;"ACME; ""Matriz"" Ltda";2026-03-01;2026-12-31` ).

    " Linhas totalmente vazias entre os dados são ignoradas e preservam o número da linha
    run_csv( io_out = out iv_title = `Linha vazia (esperado: so linha 4 aparece)`
             iv_csv =
               `cnpj;valid_from;valid_to` && lv_nl &&
               `;;` && lv_nl &&
               `44838979000490;2026-03-01;2026-12-31` ).
  ENDMETHOD.
ENDCLASS.
