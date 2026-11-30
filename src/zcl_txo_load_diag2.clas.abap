CLASS zcl_txo_load_diag2 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS to_text
      IMPORTING iv_x           TYPE xstring
      RETURNING VALUE(rv_text) TYPE string.
    METHODS to_bin
      IMPORTING iv_text     TYPE string
      RETURNING VALUE(rv_x) TYPE xstring.
    METHODS try_parse
      IMPORTING io_out   TYPE REF TO if_oo_adt_classrun_out
                iv_title TYPE string
                iv_x     TYPE xstring.
ENDCLASS.


CLASS zcl_txo_load_diag2 IMPLEMENTATION.

  METHOD to_text.
    rv_text = cl_abap_conv_codepage=>create_in( codepage = 'UTF-8' )->convert( source = iv_x ).
  ENDMETHOD.

  METHOD to_bin.
    rv_x = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = iv_text ).
  ENDMETHOD.

  METHOD try_parse.
    zcl_txo_load_parser=>parse( EXPORTING iv_content   = iv_x
                                          iv_file_type = `XLSX`
                                IMPORTING et_headers   = DATA(lt_headers)
                                          et_rows      = DATA(lt_rows)
                                          ev_error     = DATA(lv_error) ).
    DATA(lv_cols) = ``.
    LOOP AT lt_headers INTO DATA(lv_h) WHERE table_line IS NOT INITIAL.
      lv_cols = lv_cols && |[{ lv_h }]|.
    ENDLOOP.
    io_out->write( |{ iv_title }: cabeçalhos={ lines( lt_headers ) } linhas={ lines( lt_rows ) } erro=[{ lv_error }] { lv_cols }| ).
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    SELECT SINGLE file_content
      FROM ztxo_upljob
      WHERE file_name = 'Teste_Carga_IE.xlsx'
      INTO @DATA(lv_orig).

    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( zip = lv_orig ).

    out->write( |Partes do XLSX:| ).
    LOOP AT lo_zip->files INTO DATA(ls_f).
      out->write( |  { ls_f-name }| ).
    ENDLOOP.

    lo_zip->get( EXPORTING name = `xl/workbook.xml` IMPORTING content = DATA(lx_wb) ).
    out->write( |workbook.xml: { to_text( lx_wb ) }| ).

    lo_zip->get( EXPORTING name = `xl/styles.xml` IMPORTING content = DATA(lx_st) ).
    out->write( |styles.xml (inicio): { substring( val = to_text( lx_st ) len = 700 ) }| ).

    try_parse( io_out = out iv_title = `ORIGINAL            ` iv_x = lv_orig ).

    " Variante A: sem a segunda aba (LEIA-ME)
    DATA(lo_a) = NEW cl_abap_zip( ).
    lo_a->load( zip = lv_orig ).
    DATA(lv_wb_a) = replace( val = to_text( lx_wb ) pcre = `<sheet [^>]*LEIA-ME[^>]*/>` with = `` ).
    lo_a->delete( name = `xl/workbook.xml` ).
    lo_a->add( name = `xl/workbook.xml` content = to_bin( lv_wb_a ) ).
    try_parse( io_out = out iv_title = `A sem 2a aba        ` iv_x = lo_a->save( ) ).

    " Variante B: sem o formato texto (@ = numFmtId 49)
    DATA(lo_b) = NEW cl_abap_zip( ).
    lo_b->load( zip = lv_orig ).
    DATA(lv_st_b) = replace( val = to_text( lx_st ) sub = `numFmtId="49"` with = `numFmtId="0"` occ = 0 ).
    lo_b->delete( name = `xl/styles.xml` ).
    lo_b->add( name = `xl/styles.xml` content = to_bin( lv_st_b ) ).
    try_parse( io_out = out iv_title = `B sem formato texto ` iv_x = lo_b->save( ) ).

    " Variante C: as duas mudanças
    DATA(lo_c) = NEW cl_abap_zip( ).
    lo_c->load( zip = lv_orig ).
    lo_c->delete( name = `xl/workbook.xml` ).
    lo_c->add( name = `xl/workbook.xml` content = to_bin( lv_wb_a ) ).
    lo_c->delete( name = `xl/styles.xml` ).
    lo_c->add( name = `xl/styles.xml` content = to_bin( lv_st_b ) ).
    try_parse( io_out = out iv_title = `C A + B             ` iv_x = lo_c->save( ) ).
  ENDMETHOD.

ENDCLASS.

