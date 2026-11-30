CLASS zcl_txo_load_selftest DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_xl,
             c01 TYPE string, c02 TYPE string, c03 TYPE string, c04 TYPE string, c05 TYPE string,
             c06 TYPE string, c07 TYPE string, c08 TYPE string, c09 TYPE string, c10 TYPE string,
             c11 TYPE string, c12 TYPE string, c13 TYPE string, c14 TYPE string, c15 TYPE string,
             c16 TYPE string, c17 TYPE string, c18 TYPE string, c19 TYPE string, c20 TYPE string,
           END OF ty_xl,
           ty_xl_tab TYPE STANDARD TABLE OF ty_xl WITH EMPTY KEY.

    METHODS build_xlsx
      IMPORTING it_rows        TYPE ty_xl_tab
      RETURNING VALUE(rv_xlsx) TYPE xstring.

    METHODS show
      IMPORTING io_out   TYPE REF TO if_oo_adt_classrun_out
                iv_title TYPE string
                iv_error TYPE string
                it_items TYPE zcl_txo_load_validator=>ty_items
                iv_total TYPE i
                iv_valid TYPE i
                iv_errs  TYPE i.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST IMPLEMENTATION.


  METHOD build_xlsx.
    DATA(lo_write)   = xco_cp_xlsx=>document->empty( )->write_access( ).
    DATA(lo_sheet)   = lo_write->get_workbook( )->worksheet->at_position( 1 ).
    DATA(lo_pattern) = xco_cp_xlsx_selection=>pattern_builder->simple_from_to( )->get_pattern( ).
    lo_sheet->select( lo_pattern )->row_stream( )->operation->write_from( REF #( it_rows ) )->execute( ).
    rv_xlsx = lo_write->get_file_content( ).
  ENDMETHOD.


  METHOD show.
    io_out->write( |=== { iv_title } ===| ).
    IF iv_error IS NOT INITIAL.
      io_out->write( |ARQUIVO REJEITADO: { iv_error }| ).
      RETURN.
    ENDIF.
    io_out->write( |Total: { iv_total } | && |Válidas: { iv_valid } | && |Com erro: { iv_errs }| ).
    LOOP AT it_items INTO DATA(ls_item).
      io_out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.

    out->write( |CNPJ 44838979000309 válido? { zcl_txo_cnpj=>is_valid( '44838979000309' ) }| ).
    out->write( |CNPJ 44838979000490 válido? { zcl_txo_cnpj=>is_valid( '44838979000490' ) }| ).

    " ---------- 1) XLSX da RAIZ ----------
    DATA(lt_root) = VALUE ty_xl_tab(
      ( c01 = 'root_cnpj' c02 = 'group_name' c03 = 'description' c04 = 'profile_type' c05 = 'valid_from' c06 = 'valid_to' c07 = 'action' )
      ( c01 = '55555555' c02 = 'Grupo Teste' c05 = '2026-01-01' c06 = '2026-12-31' c07 = 'CREATE' )
      ( c01 = '44838979' c02 = 'Grupo X'     c05 = '2026-01-01' c06 = '2026-12-31' )
      ( c01 = 'ABC'      c02 = 'Grupo'       c05 = '2026-01-01' )
      ( c01 = '66666666'                     c05 = '01/03/2026' )
      ( c01 = '77777777' c02 = 'Grupo Y'     c05 = '2026-13-01' )
      ( c01 = '55555555' c02 = 'Duplicada'   c05 = '2026-01-01' c06 = '2026-12-31' )
      ( c01 = '88888888' c02 = 'Serial Excel' c05 = '46023' )
      ( c01 = '99999999' c02 = 'Invertida'   c05 = '2026-01-01' c06 = '2025-01-01' )
      ( c01 = '12345678' c02 = 'Update'      c05 = '2026-01-01' c07 = 'UPDATE' ) ).

    zcl_txo_load_validator=>run( EXPORTING iv_entity_type = 'ROOT'
                                           iv_file_type   = 'XLSX'
                                           iv_content     = build_xlsx( lt_root )
                                 IMPORTING et_items       = lt_items
                                           ev_total       = lv_total
                                           ev_valid       = lv_valid
                                           ev_errors      = lv_errs
                                           ev_error       = lv_error ).
    show( io_out = out iv_title = `ROOT via XLSX (esperado: 2 VA, 1 DF, 6 ER)` iv_error = lv_error
          it_items = lt_items iv_total = lv_total iv_valid = lv_valid iv_errs = lv_errs ).

    " ---------- 2) CSV do CNPJ (separador ;, aspas e vírgula dentro do campo) ----------
    DATA(lv_nl)  = cl_abap_char_utilities=>newline.
    DATA(lv_csv) =
      `root_cnpj;cnpj;legal_name;trade_name;uf;municipality_code;cnae_main;legal_nature;tax_regime;fiscal_email;valid_from;valid_to;action` && lv_nl &&
      `;44838979000309;"Filial 3, Teste";;SP;3543402;7020400;2062;01;a@b.com;2026-03-01;2026-12-31;` && lv_nl &&
      `;44838979000147;Existente;;SP;;;;;;2026-12-01;2026-12-31;` && lv_nl &&
      `;44838979000148;DV errado;;SP;;;;;;2026-01-01;;` && lv_nl &&
      `;11222333000181;Sem raiz;;SP;;;;;;2026-01-01;;` && lv_nl &&
      `;44838979000309;Duplicada;;SP;;;;;;2026-03-01;2026-12-31;` && lv_nl &&
      `;44838979000309;Sobrepoe;;SP;;;;;;2026-06-01;2026-12-31;` && lv_nl &&
      `;44838979000228;UF invalida;;XX;;;;;;2026-01-01;;` && lv_nl &&
      `;44838979000490;Email sem arroba;;SP;;;;;sememail;2026-03-01;2026-12-31;` && lv_nl &&
      `;44838979000490;Natureza fora da lista;;SP;;;9999;;;2026-03-01;2026-12-31;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'CNPJ'
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error ).
    show( io_out = out iv_title = `CNPJ via CSV (v2)` iv_error = lv_error
          it_items = lt_items iv_total = lv_total iv_valid = lv_valid iv_errs = lv_errs ).

    " ---------- 3) Cabeçalho incompleto ----------
    DATA(lt_bad) = VALUE ty_xl_tab(
      ( c01 = 'group_name' c02 = 'valid_from' )
      ( c01 = 'X' c02 = '2026-01-01' ) ).
    zcl_txo_load_validator=>run( EXPORTING iv_entity_type = 'ROOT'
                                           iv_file_type   = 'XLSX'
                                           iv_content     = build_xlsx( lt_bad )
                                 IMPORTING et_items       = lt_items
                                           ev_total       = lv_total
                                           ev_valid       = lv_valid
                                           ev_errors      = lv_errs
                                           ev_error       = lv_error ).
    show( io_out = out iv_title = `Cabeçalho sem root_cnpj (esperado: arquivo rejeitado)` iv_error = lv_error
          it_items = lt_items iv_total = lv_total iv_valid = lv_valid iv_errs = lv_errs ).
  ENDMETHOD.
ENDCLASS.
