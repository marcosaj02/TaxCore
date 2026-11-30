CLASS zcl_txo_load_selftest6 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST6 IMPLEMENTATION.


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
      `list_name;code;description;sort_no;parent_code;is_active;action` && lv_nl &&
      `tax_regime;08;Novo regime de teste;80;;X;` && lv_nl &&
      `TAX_REGIME;01;Duplicado do banco;;;;` && lv_nl &&
      `NOVA_LISTA;A;Item A;1;;;` && lv_nl &&
      `NOVA_LISTA;A;Item A de novo;2;;;` && lv_nl &&
      `nova lista;B;Nome invalido;;;;` && lv_nl &&
      `NOVA_LISTA;;Sem codigo;;;;` && lv_nl &&
      `NOVA_LISTA;C;;;;;` && lv_nl &&
      `NOVA_LISTA;D;Ordem ruim;abc;;;` && lv_nl &&
      `NOVA_LISTA;E;Ativo ruim;;;S;` && lv_nl &&
      `NOVA_LISTA;F;Update;;;;UPDATE`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'CODELIST'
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
    out->write( |CODELIST: válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 2 válidas, 8 com erro)| ).
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
