CLASS zcl_txo_load_selftest5 DEFINITION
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



CLASS ZCL_TXO_LOAD_SELFTEST5 IMPLEMENTATION.


  METHOD run_csv.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.
    DATA lv_short TYPE string.
    DATA lv_vonly TYPE abap_boolean.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = iv_entity
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = iv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error
                ev_error_short = lv_short
                ev_validate_only = lv_vonly ).

    io_out->write( |=== { iv_title } ===| ).
    IF lv_error IS NOT INITIAL.
      io_out->write( |REJEITADO: { lv_short }| ).
      RETURN.
    ENDIF.
    io_out->write( |Somente validação? { xsdbool( lv_vonly = abap_true ) }  Válidas: { lv_valid }  Com erro: { lv_errs }| ).
    LOOP AT lt_items INTO DATA(ls_item).
      io_out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    " 1) Como o seu arquivo: cnpj e outras colunas, sem valid_from
    run_csv( io_out = out iv_entity = `CNPJ` iv_title = `CNPJ sem valid_from (esperado: modo so validacao)`
             iv_csv = `cnpj;legal_name;uf` && lv_nl &&
                      `44838979000309;Filial 3;SP` && lv_nl &&
                      `44838979000148;DV errado;SP` && lv_nl &&
                      `11222333000181;Sem raiz;SP` && lv_nl &&
                      `44838979000147;Ja existe;SP` ).

    " 2) Falta valid_from E outra coluna obrigatória: continua rejeitado
    run_csv( io_out = out iv_entity = `ROOT` iv_title = `ROOT sem valid_from e sem group_name (esperado: rejeitado)`
             iv_csv = `root_cnpj;description` && lv_nl && `55555555;x` ).

    " 3) valid_from presente e vazio: erro por linha (nao e modo so validacao)
    run_csv( io_out = out iv_entity = `CNPJ` iv_title = `valid_from presente mas vazio (esperado: erro por linha)`
             iv_csv = `cnpj;valid_from` && lv_nl && `44838979000309;` ).
  ENDMETHOD.
ENDCLASS.
