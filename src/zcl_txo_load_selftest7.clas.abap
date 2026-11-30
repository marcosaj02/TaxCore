CLASS zcl_txo_load_selftest7 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST7 IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.
    DATA lv_short TYPE string.
    DATA lv_vonly TYPE abap_boolean.

    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) =
      `cnpj;uf;state_reg;is_exempt;fiscal_profile;valid_from;valid_to;action` && lv_nl &&
      `44838979000228;SP;123.456.789.012;;Contribuinte;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;SP;123456789012;;;2026-12-01;2026-12-31;` && lv_nl &&
      `44838979000228;RJ;;X;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;MG;999888777;;;2027-01-01;;` && lv_nl &&
      `11222333000181;SP;111222333;;;2026-10-01;;` && lv_nl &&
      `44838979000148;SP;111222333;;;2026-10-01;;` && lv_nl &&
      `44838979000228;XX;111222333;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;BA;;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;PR;AB*12;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;SC;123;X;;2026-10-01;2026-12-31;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'IE'
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error
                ev_error_short = lv_short
                ev_validate_only = lv_vonly ).

    IF lv_error IS NOT INITIAL.
      out->write( |REJEITADO: { lv_short }| ).
      RETURN.
    ENDIF.
    out->write( |IE: válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 2 válidas, 8 com erro)| ).
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
