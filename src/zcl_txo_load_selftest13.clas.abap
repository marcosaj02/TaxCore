CLASS zcl_txo_load_selftest13 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS run_one
      IMPORTING io_out TYPE REF TO if_oo_adt_classrun_out
                iv_ent TYPE string
                iv_csv TYPE string
                iv_exp TYPE string.
ENDCLASS.


CLASS zcl_txo_load_selftest13 IMPLEMENTATION.

  METHOD run_one.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.
    DATA lv_short TYPE string.
    DATA lv_vonly TYPE abap_boolean.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = CONV #( iv_ent )
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = iv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error
                ev_error_short = lv_short
                ev_validate_only = lv_vonly ).

    IF lv_error IS NOT INITIAL.
      io_out->write( |=== { iv_ent }: REJEITADO: { lv_short }| ).
      RETURN.
    ENDIF.
    io_out->write( |=== { iv_ent }: válidas { lv_valid } com erro { lv_errs } (esperado { iv_exp })| ).
    LOOP AT lt_items INTO DATA(ls_item).
      io_out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA(n) = cl_abap_char_utilities=>newline.

    run_one( io_out = out iv_ent = `COMP` iv_exp = `1 válida, 2 com erro`
      iv_csv = `company_code;company_name;country;currency;chart_of_accounts;valid_from;valid_to;action` && n &&
               `1000;Empresa Matriz;BRA;BRL;CAB;2026-01-01;;` && n &&
               `1000;Empresa Matriz;BRA;BRL;CAB;2026-06-01;;` && n &&
               `20;Sem pais;;BRL;CAB;2026-01-01;;` ).

    run_one( io_out = out iv_ent = `PLANT` iv_exp = `0 válidas, 2 com erro (não há empresa cadastrada)`
      iv_csv = `plant;plant_name;company_code;valuation_area;uf;valid_from;valid_to;action` && n &&
               `1001;Centro Matriz;1000;;SP;2026-01-01;;` && n &&
               `1002;Centro Filial;1000;;ZZ;2026-01-01;;` ).

    run_one( io_out = out iv_ent = `CCTR` iv_exp = `0 válidas, 1 com erro`
      iv_csv = `controlling_area;cost_center;cost_center_name;company_code;profit_center;valid_from;valid_to;action` && n &&
               `1000;CC1000;Administrativo;1000;;2026-01-01;;` ).

    run_one( io_out = out iv_ent = `GLAC` iv_exp = `1 válida, 1 com erro`
      iv_csv = `chart_of_accounts;gl_account;gl_name;account_group;is_blocked;valid_from;valid_to;action` && n &&
               `CAB;1110000;Caixa;ATIV;;2026-01-01;;` && n &&
               `CAB;1120000;Banco;ATIV;Z;2026-01-01;;` ).

    run_one( io_out = out iv_ent = `ORGMAP` iv_exp = `0 válidas, 2 com erro`
      iv_csv = `cnpj;company_code;plant;fiscal_unit;valid_from;valid_to;action` && n &&
               `44838979000147;1000;1001;;2026-11-01;2099-12-31;` && n &&
               `11222333000181;1000;1001;;2026-11-01;2099-12-31;` ).

    run_one( io_out = out iv_ent = `ACCLINK` iv_exp = `0 válidas, 2 com erro`
      iv_csv = `cnpj;company_code;controlling_area;cost_center;ledger;chart_of_accounts;currency;valuation_area;valid_from;valid_to;action` && n &&
               `44838979000147;1000;1000;CC1000;0L;CAB;BRL;;2026-11-01;2099-12-31;` && n &&
               `44838979000147;1000;;CC1000;0L;CAB;BRL;;2026-11-01;2099-12-31;` ).
  ENDMETHOD.

ENDCLASS.

