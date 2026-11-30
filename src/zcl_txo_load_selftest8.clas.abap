CLASS zcl_txo_load_selftest8 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_load_selftest8 IMPLEMENTATION.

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
      `cnpj;municipality_code;municipal_reg;valid_from;valid_to;action` && lv_nl &&
      `44838979000228;3543402;1.234.567-8;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;3543402;1234567;2026-12-01;2026-12-31;` && lv_nl &&
      `44838979000228;3550308;7654321;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;3304557;555;2027-01-01;;` && lv_nl &&
      `11222333000181;3543402;123;2026-10-01;;` && lv_nl &&
      `44838979000148;3543402;123;2026-10-01;;` && lv_nl &&
      `44838979000228;ABC;123;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;3106200;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;4106902;AB*1;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000147;3550308;99999;2026-11-01;2099-12-31;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'IM'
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
    out->write( |IM: válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 3 válidas, 7 com erro)| ).
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

