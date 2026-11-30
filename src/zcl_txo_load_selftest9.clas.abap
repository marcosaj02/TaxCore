CLASS zcl_txo_load_selftest9 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_load_selftest9 IMPLEMENTATION.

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
      `cnpj;addr_type;country;uf;municipality_code;city;district;street;house_no;complement;postal_code;valid_from;valid_to;action` && lv_nl &&
      `44838979000228;FI;BRA;SP;3543402;Ribeirao Preto;Centro;Rua A;100;;14000-000;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;FI;;SP;;;;Rua B;200;;;2026-12-01;2026-12-31;` && lv_nl &&
      `44838979000228;CO;;RJ;;Rio;;Rua C;S/N;;123;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;CB;BRA;MG;;;;Rua D;1;;;2027-01-01;;` && lv_nl &&
      `11222333000181;FI;;SP;;;;Rua E;1;;;2026-10-01;;` && lv_nl &&
      `44838979000148;FI;;SP;;;;Rua F;1;;;2026-10-01;;` && lv_nl &&
      `44838979000228;XX;;SP;;;;Rua G;1;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;CO;;ZZ;;;;Rua H;1;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;CO;;SP;;;;;1;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;CO;;SP;abc;;;Rua I;1;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000147;FI;;SP;;;;Rua J;5;;01310100;2026-11-01;2099-12-31;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'ADDR'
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
    out->write( |ADDR: válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 3 válidas, 8 com erro)| ).
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

