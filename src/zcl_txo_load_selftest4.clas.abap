CLASS zcl_txo_load_selftest4 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS run_csv
      IMPORTING io_out    TYPE REF TO if_oo_adt_classrun_out
                iv_entity TYPE string
                iv_title  TYPE string
                iv_csv    TYPE string.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST4 IMPLEMENTATION.


  METHOD run_csv.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.
    DATA lv_short TYPE string.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = iv_entity
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = iv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error
                ev_error_short = lv_short ).

    io_out->write( |=== { iv_title } ===| ).
    IF lv_error IS NOT INITIAL.
      io_out->write( |REJEITADO (curto, { strlen( lv_short ) } car.): { lv_short }| ).
      io_out->write( |         (completo): { lv_error }| ).
      RETURN.
    ENDIF.
    io_out->write( |Válidas: { lv_valid }  Com erro: { lv_errs }| ).
    LOOP AT lt_items INTO DATA(ls_item).
      " Replica a montagem da mensagem de tela: "Linha N: primeiro motivo" (<= 50)
      DATA(lv_err) = condense( CONV string( ls_item-error_text ) ).
      IF contains( val = lv_err sub = ` | ` ).
        lv_err = substring_before( val = lv_err sub = ` | ` ).
      ENDIF.
      DATA(lv_line) = |Linha { ls_item-row_no }: { lv_err }|.
      IF strlen( lv_line ) > 50.
        lv_line = substring( val = lv_line off = 0 len = 47 ) && `...`.
      ENDIF.
      io_out->write( |  [{ ls_item-status }] { lv_line }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    " 1) Arquivo igual ao seu: tem cnpj, mas falta valid_from
    run_csv( io_out = out iv_entity = `CNPJ` iv_title = `CNPJ sem valid_from`
             iv_csv = `cnpj;legal_name;uf` && lv_nl && `44838979000309;Filial;SP` ).

    " 2) Várias colunas faltando na raiz
    run_csv( io_out = out iv_entity = `ROOT` iv_title = `ROOT sem 3 colunas obrigatorias`
             iv_csv = `description;valid_to` && lv_nl && `x;2026-12-31` ).

    " 3) Erros por linha (CNPJ)
    run_csv( io_out = out iv_entity = `CNPJ` iv_title = `CNPJ com varios erros por linha`
             iv_csv = `cnpj;uf;legal_nature;tax_regime;valid_from;valid_to;action` && lv_nl &&
                      `44838979000148;SP;;;2026-01-01;;` && lv_nl &&
                      `11222333000181;SP;;;2026-01-01;;` && lv_nl &&
                      `44838979000147;SP;;;2026-12-01;2026-12-31;` && lv_nl &&
                      `44838979000309;XX;9999;99;2026-03-01;2026-12-31;UPDATE` && lv_nl &&
                      `44838979000309;SP;;;2026-13-40;;` ).

    " 4) Erros por linha (raiz)
    run_csv( io_out = out iv_entity = `ROOT` iv_title = `ROOT com erros por linha`
             iv_csv = `root_cnpj;group_name;valid_from;valid_to` && lv_nl &&
                      `ABC;G;2026-01-01;` && lv_nl &&
                      `44838979;G;2026-01-01;2026-12-31` && lv_nl &&
                      `55555555;;2026-01-01;` && lv_nl &&
                      `66666666;G;2026-12-31;2026-01-01` ).
  ENDMETHOD.
ENDCLASS.
