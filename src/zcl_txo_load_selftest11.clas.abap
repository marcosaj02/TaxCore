CLASS zcl_txo_load_selftest11 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_load_selftest11 IMPLEMENTATION.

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
      `scope_type;scope_key;param_code;param_value;data_type;valid_from;valid_to;action` && lv_nl &&
      `GLOBAL;;ALLOW_IE_EXEMPT;FALSE;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44.838.979/0001-47;ALLOW_IE_EXEMPT;TRUE;B;2026-11-01;;` && lv_nl &&
      `ROOT;44838979;ALLOW_IE_EXEMPT;TRUE;B;2026-11-01;2026-12-31;` && lv_nl &&
      `IE;44838979000147/SP;ALLOW_IE_EXEMPT;true;B;2026-11-01;;` && lv_nl &&
      `CNPJ;44838979000147;ALLOW_IE_EXEMPT;FALSE;B;2027-01-01;;` && lv_nl &&
      `GLOBAL;X;ALLOW_IE_EXEMPT;TRUE;B;2026-01-01;;` && lv_nl &&
      `ROOT;99999999;ALLOW_IE_EXEMPT;TRUE;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44838979000147;NAO_EXISTE;TRUE;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44838979000228;ALLOW_IE_EXEMPT;talvez;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44838979000228;ALLOW_IE_EXEMPT;abc;N;2026-01-01;;` && lv_nl &&
      `IE;44838979000147/RJ;ALLOW_IE_EXEMPT;TRUE;B;2026-01-01;;` && lv_nl &&
      `IE;44838979000147/MG;ALLOW_IE_EXEMPT;TRUE;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44838979000228;ALLOW_IE_EXEMPT;2026-13-45;D;2026-01-01;;` && lv_nl &&
      `XYZ;;ALLOW_IE_EXEMPT;TRUE;B;2026-01-01;;` && lv_nl &&
      `CNPJ;44838979000228;ALLOW_IE_EXEMPT;TRUE;Q;2026-01-01;;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'PARAM'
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
    out->write( |PARAM: total { lv_total } | && |válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 15 total, 5 válidas, 10 com erro)| ).
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

