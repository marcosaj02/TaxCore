CLASS zcl_txo_load_parser DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_row,
             row_no TYPE i,
             cells  TYPE zif_txo_load_entity=>ty_cells,
           END OF ty_row,
           ty_rows TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.

    " Lê o arquivo (XLSX: primeira aba; CSV: UTF-8, separador ; , ou tab).
    " A primeira linha não vazia é o cabeçalho (colunas em minúsculas).
    " et_rows traz as linhas de dados não vazias, com o número da linha original.
    CLASS-METHODS parse
      IMPORTING iv_content   TYPE xstring
                iv_file_type TYPE string
      EXPORTING et_headers   TYPE string_table
                et_rows      TYPE ty_rows
                ev_error     TYPE string.

  PRIVATE SECTION.
    TYPES ty_matrix TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.

    CLASS-METHODS read_xlsx
      IMPORTING iv_content TYPE xstring
      EXPORTING et_matrix  TYPE ty_matrix
                ev_error   TYPE string.

    CLASS-METHODS read_csv
      IMPORTING iv_content TYPE xstring
      EXPORTING et_matrix  TYPE ty_matrix
                ev_error   TYPE string.

    " Leitor reserva: abre o ZIP do XLSX e lê o XML da primeira aba. Usado quando o
    " XCO não encontra células (ex.: textos gravados inline, sem sharedStrings.xml).
    CLASS-METHODS read_xlsx_raw
      IMPORTING iv_content TYPE xstring
      EXPORTING et_matrix  TYPE ty_matrix
                ev_error   TYPE string.

    CLASS-METHODS read_json
      IMPORTING iv_content TYPE xstring
      EXPORTING et_matrix  TYPE ty_matrix
                ev_error   TYPE string.

    CLASS-METHODS read_json_str
      IMPORTING iv_text TYPE string
      CHANGING  cv_pos  TYPE i
                cv_str  TYPE string.

    CLASS-METHODS is_blank
      IMPORTING it_matrix       TYPE ty_matrix
      RETURNING VALUE(rv_blank) TYPE abap_boolean.

    CLASS-METHODS zip_text
      IMPORTING io_zip         TYPE REF TO cl_abap_zip
                iv_name        TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    CLASS-METHODS xml_unescape
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    CLASS-METHODS col_index
      IMPORTING iv_letters      TYPE string
      RETURNING VALUE(rv_index) TYPE i.

    CLASS-METHODS split_line
      IMPORTING iv_line          TYPE string
                iv_delim         TYPE string
      RETURNING VALUE(rt_fields) TYPE string_table.

    CLASS-METHODS build_rows
      IMPORTING it_matrix  TYPE ty_matrix
      EXPORTING et_headers TYPE string_table
                et_rows    TYPE ty_rows.
ENDCLASS.



CLASS ZCL_TXO_LOAD_PARSER IMPLEMENTATION.


  METHOD parse.
    CLEAR: et_headers, et_rows, ev_error.

    DATA lt_matrix TYPE ty_matrix.

    CASE to_upper( iv_file_type ).
      WHEN 'XLSX'.
        read_xlsx( EXPORTING iv_content = iv_content
                   IMPORTING et_matrix  = lt_matrix
                             ev_error   = ev_error ).
        IF is_blank( lt_matrix ) = abap_true.
          " O XCO não viu nenhuma célula: tenta o leitor próprio
          DATA lv_err_raw TYPE string.
          read_xlsx_raw( EXPORTING iv_content = iv_content
                         IMPORTING et_matrix  = DATA(lt_raw)
                                   ev_error   = lv_err_raw ).
          IF is_blank( lt_raw ) = abap_false.
            lt_matrix = lt_raw.
            CLEAR ev_error.
          ENDIF.
        ENDIF.
      WHEN 'JSON'.
        read_json( EXPORTING iv_content = iv_content
                   IMPORTING et_matrix  = lt_matrix
                             ev_error   = ev_error ).
      WHEN 'CSV'.
        read_csv( EXPORTING iv_content = iv_content
                  IMPORTING et_matrix  = lt_matrix
                            ev_error   = ev_error ).
      WHEN OTHERS.
        ev_error = |Tipo de arquivo não suportado: { iv_file_type }.|.
    ENDCASE.

    IF ev_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    build_rows( EXPORTING it_matrix  = lt_matrix
                IMPORTING et_headers = et_headers
                          et_rows    = et_rows ).
  ENDMETHOD.


  METHOD read_xlsx.
    " Até 20 colunas por linha (os modelos da ET têm no máximo 14).
    TYPES: BEGIN OF ty_xl,
             c01 TYPE string, c02 TYPE string, c03 TYPE string, c04 TYPE string, c05 TYPE string,
             c06 TYPE string, c07 TYPE string, c08 TYPE string, c09 TYPE string, c10 TYPE string,
             c11 TYPE string, c12 TYPE string, c13 TYPE string, c14 TYPE string, c15 TYPE string,
             c16 TYPE string, c17 TYPE string, c18 TYPE string, c19 TYPE string, c20 TYPE string,
           END OF ty_xl.
    DATA lt_xl TYPE STANDARD TABLE OF ty_xl WITH EMPTY KEY.

    CLEAR: et_matrix, ev_error.

    TRY.
        DATA(lo_doc)       = xco_cp_xlsx=>document->for_file_content( iv_content )->read_access( ).
        DATA(lo_worksheet) = lo_doc->get_workbook( )->worksheet->at_position( 1 ).
        DATA(lo_pattern)   = xco_cp_xlsx_selection=>pattern_builder->simple_from_to( )->get_pattern( ).

        DATA(lo_execute) = lo_worksheet->select( lo_pattern )->row_stream( )->operation->write_to( REF #( lt_xl ) ).
        lo_execute->set_value_transformation( xco_cp_xlsx_read_access=>value_transformation->string_value
          )->if_xco_xlsx_ra_operation~execute( ).
      CATCH cx_root INTO DATA(lx_xlsx).
        ev_error = |Não foi possível ler o XLSX: { lx_xlsx->get_text( ) }|.
        RETURN.
    ENDTRY.

    DATA lt_cols TYPE string_table.
    DATA lv_text TYPE string.

    LOOP AT lt_xl ASSIGNING FIELD-SYMBOL(<ls_xl>).
      CLEAR lt_cols.
      DO 20 TIMES.
        ASSIGN COMPONENT sy-index OF STRUCTURE <ls_xl> TO FIELD-SYMBOL(<lv_col>).
        IF sy-subrc = 0.
          lv_text = <lv_col>.
        ELSE.
          CLEAR lv_text.
        ENDIF.
        APPEND lv_text TO lt_cols.
      ENDDO.
      APPEND lt_cols TO et_matrix.
    ENDLOOP.
  ENDMETHOD.


  METHOD read_csv.
    CLEAR: et_matrix, ev_error.

    " Remove o BOM do UTF-8, se houver
    DATA(lv_bytes) = iv_content.
    IF xstrlen( lv_bytes ) >= 3 AND lv_bytes(3) = CONV xstring( 'EFBBBF' ).
      lv_bytes = lv_bytes+3.
    ENDIF.

    DATA lv_text TYPE string.
    TRY.
        lv_text = cl_abap_conv_codepage=>create_in( codepage = 'UTF-8' )->convert( source = lv_bytes ).
      CATCH cx_root INTO DATA(lx_conv).
        ev_error = |Não foi possível ler o CSV (use UTF-8): { lx_conv->get_text( ) }|.
        RETURN.
    ENDTRY.

    SPLIT lv_text AT cl_abap_char_utilities=>newline INTO TABLE DATA(lt_lines).

    " Separador: o mais frequente na primeira linha não vazia
    DATA lv_delim TYPE string VALUE `;`.
    LOOP AT lt_lines INTO DATA(lv_first) WHERE table_line IS NOT INITIAL.
      DATA(lv_semi)  = count( val = lv_first sub = `;` ).
      DATA(lv_comma) = count( val = lv_first sub = `,` ).
      DATA(lv_tab)   = count( val = lv_first sub = cl_abap_char_utilities=>horizontal_tab ).
      IF lv_comma > lv_semi AND lv_comma >= lv_tab.
        lv_delim = `,`.
      ELSEIF lv_tab > lv_semi AND lv_tab > lv_comma.
        lv_delim = cl_abap_char_utilities=>horizontal_tab.
      ENDIF.
      EXIT.
    ENDLOOP.

    LOOP AT lt_lines INTO DATA(lv_line).
      lv_line = replace( val = lv_line sub = cl_abap_char_utilities=>cr_lf+0(1) with = `` occ = 0 ).
      APPEND split_line( iv_line = lv_line iv_delim = lv_delim ) TO et_matrix.
    ENDLOOP.
  ENDMETHOD.


  METHOD read_json_str.
    " cv_pos aponta para a aspa de abertura; devolve o texto e deixa cv_pos DEPOIS da aspa de fechamento.
    DATA lv_ch  TYPE string.
    DATA lv_nx  TYPE string.
    DATA lv_hex TYPE string.
    CLEAR cv_str.
    DATA(lv_len) = strlen( iv_text ).
    cv_pos = cv_pos + 1.
    WHILE cv_pos < lv_len.
      lv_ch = substring( val = iv_text off = cv_pos len = 1 ).
      IF lv_ch = `\`.
        cv_pos = cv_pos + 1.
        IF cv_pos >= lv_len.
          EXIT.
        ENDIF.
        lv_nx = substring( val = iv_text off = cv_pos len = 1 ).
        CASE lv_nx.
          WHEN `n`.
            cv_str = cv_str && cl_abap_char_utilities=>newline.
          WHEN `t`.
            cv_str = cv_str && cl_abap_char_utilities=>horizontal_tab.
          WHEN `r`.
            " ignora
          WHEN `u`.
            IF cv_pos + 4 < lv_len.
              lv_hex = to_upper( substring( val = iv_text off = cv_pos + 1 len = 4 ) ).
              TRY.
                  cv_str = cv_str && cl_abap_conv_codepage=>create_in( codepage = 'UTF-16BE' )->convert( source = CONV xstring( lv_hex ) ).
                CATCH cx_root.
                  cv_str = cv_str && `?`.
              ENDTRY.
              cv_pos = cv_pos + 4.
            ENDIF.
          WHEN OTHERS.
            cv_str = cv_str && lv_nx.
        ENDCASE.
      ELSEIF lv_ch = `"`.
        cv_pos = cv_pos + 1.
        RETURN.
      ELSE.
        cv_str = cv_str && lv_ch.
      ENDIF.
      cv_pos = cv_pos + 1.
    ENDWHILE.
  ENDMETHOD.


  METHOD read_json.
    " Lista de objetos planos ([{...},{...}]) ou envelope {"entityType":..., "records":[...]}.
    " Valores aninhados (objetos ou listas dentro de um registro) não são suportados.
    TYPES: BEGIN OF ty_kv,
             key TYPE string,
             val TYPE string,
           END OF ty_kv,
           ty_rec TYPE STANDARD TABLE OF ty_kv WITH EMPTY KEY.
    DATA lt_recs TYPE STANDARD TABLE OF ty_rec WITH EMPTY KEY.
    DATA lt_keys TYPE string_table.
    DATA ls_rec  TYPE ty_rec.
    DATA lv_key  TYPE string.
    DATA lv_val  TYPE string.
    DATA lv_ch   TYPE string.
    DATA lv_text TYPE string.
    DATA lv_ws   TYPE string.

    CLEAR: et_matrix, ev_error.
    lv_ws = ` ` && cl_abap_char_utilities=>horizontal_tab && cl_abap_char_utilities=>newline && cl_abap_char_utilities=>cr_lf+0(1).

    DATA(lv_bytes) = iv_content.
    IF xstrlen( lv_bytes ) >= 3 AND lv_bytes(3) = CONV xstring( 'EFBBBF' ).
      lv_bytes = lv_bytes+3.
    ENDIF.
    TRY.
        lv_text = cl_abap_conv_codepage=>create_in( codepage = 'UTF-8' )->convert( source = lv_bytes ).
      CATCH cx_root INTO DATA(lx_conv).
        ev_error = |Não foi possível ler o JSON (use UTF-8): { lx_conv->get_text( ) }|.
        RETURN.
    ENDTRY.

    DATA(lv_len) = strlen( lv_text ).
    DATA(lv_pos) = find( val = lv_text sub = `"records"` ).
    IF lv_pos >= 0.
      lv_pos = find( val = lv_text sub = `[` off = lv_pos ).
    ELSE.
      lv_pos = find( val = lv_text sub = `[` ).
    ENDIF.
    IF lv_pos < 0.
      ev_error = `JSON: não achei a lista de registros.`.
      RETURN.
    ENDIF.
    lv_pos = lv_pos + 1.

    WHILE lv_pos < lv_len.
      lv_ch = substring( val = lv_text off = lv_pos len = 1 ).
      IF lv_ch = `]`.
        EXIT.
      ELSEIF lv_ch = `{`.
        CLEAR ls_rec.
        lv_pos = lv_pos + 1.
        WHILE lv_pos < lv_len.
          lv_ch = substring( val = lv_text off = lv_pos len = 1 ).
          IF lv_ch = `}`.
            lv_pos = lv_pos + 1.
            EXIT.
          ELSEIF lv_ch = `"`.
            read_json_str( EXPORTING iv_text = lv_text CHANGING cv_pos = lv_pos cv_str = lv_key ).
            WHILE lv_pos < lv_len AND substring( val = lv_text off = lv_pos len = 1 ) <> `:`.
              lv_pos = lv_pos + 1.
            ENDWHILE.
            lv_pos = lv_pos + 1.
            WHILE lv_pos < lv_len AND find( val = lv_ws sub = substring( val = lv_text off = lv_pos len = 1 ) ) >= 0.
              lv_pos = lv_pos + 1.
            ENDWHILE.
            CLEAR lv_val.
            IF lv_pos < lv_len AND substring( val = lv_text off = lv_pos len = 1 ) = `"`.
              read_json_str( EXPORTING iv_text = lv_text CHANGING cv_pos = lv_pos cv_str = lv_val ).
            ELSE.
              WHILE lv_pos < lv_len.
                lv_ch = substring( val = lv_text off = lv_pos len = 1 ).
                IF lv_ch = `,` OR lv_ch = `}` OR find( val = lv_ws sub = lv_ch ) >= 0.
                  EXIT.
                ENDIF.
                lv_val = lv_val && lv_ch.
                lv_pos = lv_pos + 1.
              ENDWHILE.
              IF lv_val = `null`.
                CLEAR lv_val.
              ENDIF.
            ENDIF.
            DATA(lv_k) = to_lower( condense( lv_key ) ).
            APPEND VALUE #( key = lv_k val = lv_val ) TO ls_rec.
            IF NOT line_exists( lt_keys[ table_line = lv_k ] ).
              APPEND lv_k TO lt_keys.
            ENDIF.
          ELSE.
            lv_pos = lv_pos + 1.
          ENDIF.
        ENDWHILE.
        APPEND ls_rec TO lt_recs.
      ELSE.
        lv_pos = lv_pos + 1.
      ENDIF.
    ENDWHILE.

    IF lt_recs IS INITIAL.
      ev_error = `JSON: nenhum registro encontrado.`.
      RETURN.
    ENDIF.

    APPEND lt_keys TO et_matrix.
    LOOP AT lt_recs INTO DATA(lt_rec).
      DATA(lt_row) = VALUE string_table( ).
      LOOP AT lt_keys INTO DATA(lv_hk).
        APPEND COND string( WHEN line_exists( lt_rec[ key = lv_hk ] ) THEN lt_rec[ key = lv_hk ]-val ELSE `` ) TO lt_row.
      ENDLOOP.
      APPEND lt_row TO et_matrix.
    ENDLOOP.
  ENDMETHOD.


  METHOD is_blank.
    rv_blank = abap_true.
    LOOP AT it_matrix INTO DATA(lt_row).
      LOOP AT lt_row INTO DATA(lv_cell).
        DATA(lv_c) = condense( lv_cell ).
        IF lv_c IS NOT INITIAL.
          rv_blank = abap_false.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD xml_unescape.
    rv_text = iv_text.
    rv_text = replace( val = rv_text sub = `&lt;`   with = `<` occ = 0 ).
    rv_text = replace( val = rv_text sub = `&gt;`   with = `>` occ = 0 ).
    rv_text = replace( val = rv_text sub = `&quot;` with = `"` occ = 0 ).
    rv_text = replace( val = rv_text sub = `&apos;` with = `'` occ = 0 ).
    rv_text = replace( val = rv_text sub = `&amp;`  with = `&` occ = 0 ).
  ENDMETHOD.


  METHOD col_index.
    " Letras da coluna (A, B, ..., AA) para número (1, 2, ..., 27)
    CONSTANTS lc_abc TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.
    DATA lv_ch  TYPE string.
    DATA lv_pos TYPE i.
    DATA lv_i   TYPE i.
    DATA(lv_len) = strlen( iv_letters ).
    WHILE lv_i < lv_len.
      lv_ch  = substring( val = iv_letters off = lv_i len = 1 ).
      lv_pos = find( val = lc_abc sub = lv_ch ) + 1.
      rv_index = rv_index * 26 + lv_pos.
      lv_i = lv_i + 1.
    ENDWHILE.
  ENDMETHOD.


  METHOD zip_text.
    DATA lx TYPE xstring.
    READ TABLE io_zip->files WITH KEY name = iv_name TRANSPORTING NO FIELDS.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    io_zip->get( EXPORTING name = iv_name IMPORTING content = lx EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      TRY.
          rv_text = cl_abap_conv_codepage=>create_in( codepage = 'UTF-8' )->convert( source = lx ).
        CATCH cx_root.
          CLEAR rv_text.
      ENDTRY.
    ENDIF.
  ENDMETHOD.


  METHOD read_xlsx_raw.
    TYPES: BEGIN OF ty_cell,
             row TYPE i,
             col TYPE i,
             val TYPE string,
           END OF ty_cell.
    DATA lt_cells  TYPE STANDARD TABLE OF ty_cell WITH EMPTY KEY.
    DATA lt_shared TYPE string_table.
    DATA lv_rid    TYPE string.
    DATA lv_target TYPE string.
    DATA lv_letters TYPE string.
    DATA lv_digits  TYPE string.
    DATA lv_type    TYPE string.
    DATA lv_vtxt    TYPE string.

    CLEAR: et_matrix, ev_error.

    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( EXPORTING zip = iv_content EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      ev_error = `Arquivo XLSX inválido (não é um ZIP).`.
      RETURN.
    ENDIF.

    " Textos compartilhados, se existirem
    DATA(lv_ss) = zip_text( io_zip = lo_zip iv_name = `xl/sharedStrings.xml` ).
    IF lv_ss IS NOT INITIAL.
      FIND ALL OCCURRENCES OF PCRE `(?s)<si\b[^>]*?/>|<si\b[^>]*>(.*?)</si>` IN lv_ss RESULTS DATA(lt_si).
      LOOP AT lt_si INTO DATA(ls_si).
        DATA(lv_txt) = ``.
        IF lines( ls_si-submatches ) >= 1 AND ls_si-submatches[ 1 ]-offset >= 0.
          DATA(lv_si) = substring( val = lv_ss off = ls_si-submatches[ 1 ]-offset len = ls_si-submatches[ 1 ]-length ).
          FIND ALL OCCURRENCES OF PCRE `(?s)<t\b[^>]*>(.*?)</t>` IN lv_si RESULTS DATA(lt_t).
          LOOP AT lt_t INTO DATA(ls_t).
            lv_txt = lv_txt && substring( val = lv_si off = ls_t-submatches[ 1 ]-offset len = ls_t-submatches[ 1 ]-length ).
          ENDLOOP.
        ENDIF.
        APPEND xml_unescape( lv_txt ) TO lt_shared.
      ENDLOOP.
    ENDIF.

    " Primeira aba (ordem do workbook.xml), com o caminho dado em workbook.xml.rels
    DATA(lv_sheet_path) = `xl/worksheets/sheet1.xml`.
    DATA(lv_wb) = zip_text( io_zip = lo_zip iv_name = `xl/workbook.xml` ).
    FIND PCRE `(?s)<sheet\b[^>]*?r:id="([^"]+)"` IN lv_wb SUBMATCHES lv_rid.
    IF sy-subrc = 0.
      DATA(lv_rels) = zip_text( io_zip = lo_zip iv_name = `xl/_rels/workbook.xml.rels` ).
      FIND ALL OCCURRENCES OF PCRE `<Relationship\b[^>]*>` IN lv_rels RESULTS DATA(lt_rel).
      LOOP AT lt_rel INTO DATA(ls_rel).
        DATA(lv_el) = substring( val = lv_rels off = ls_rel-offset len = ls_rel-length ).
        IF lv_el CS |Id="{ lv_rid }"|.
          FIND PCRE `Target="([^"]+)"` IN lv_el SUBMATCHES lv_target.
          IF sy-subrc = 0.
            IF substring( val = lv_target off = 0 len = 1 ) = `/`.
              lv_sheet_path = substring( val = lv_target off = 1 ).
            ELSE.
              lv_sheet_path = |xl/{ lv_target }|.
            ENDIF.
          ENDIF.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    DATA(lv_sheet) = zip_text( io_zip = lo_zip iv_name = lv_sheet_path ).
    IF lv_sheet IS INITIAL.
      ev_error = `Não foi possível localizar a primeira aba do XLSX.`.
      RETURN.
    ENDIF.

    " Células: <c r="A1" t="s"><v>0</v></c>, inline <is><t>..</t></is> ou vazias <c .../>
    FIND ALL OCCURRENCES OF PCRE `(?s)<c\b([^>]*?)(?:/>|>(.*?)</c>)` IN lv_sheet RESULTS DATA(lt_c).
    LOOP AT lt_c INTO DATA(ls_c).
      DATA(lv_attr) = substring( val = lv_sheet off = ls_c-submatches[ 1 ]-offset len = ls_c-submatches[ 1 ]-length ).
      DATA(lv_inner) = ``.
      IF lines( ls_c-submatches ) >= 2 AND ls_c-submatches[ 2 ]-offset >= 0.
        lv_inner = substring( val = lv_sheet off = ls_c-submatches[ 2 ]-offset len = ls_c-submatches[ 2 ]-length ).
      ENDIF.

      CLEAR: lv_letters, lv_digits, lv_type.
      FIND PCRE `\br="([A-Z]+)(\d+)"` IN lv_attr SUBMATCHES lv_letters lv_digits.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      FIND PCRE `\bt="([^"]+)"` IN lv_attr SUBMATCHES lv_type.

      DATA(lv_val) = ``.
      CASE lv_type.
        WHEN `inlineStr`.
          FIND ALL OCCURRENCES OF PCRE `(?s)<t\b[^>]*>(.*?)</t>` IN lv_inner RESULTS DATA(lt_it).
          LOOP AT lt_it INTO DATA(ls_it).
            lv_val = lv_val && substring( val = lv_inner off = ls_it-submatches[ 1 ]-offset len = ls_it-submatches[ 1 ]-length ).
          ENDLOOP.
          lv_val = xml_unescape( lv_val ).
        WHEN `s`.
          CLEAR lv_vtxt.
          FIND PCRE `(?s)<v[^>]*>(.*?)</v>` IN lv_inner SUBMATCHES lv_vtxt.
          IF sy-subrc = 0 AND lv_vtxt IS NOT INITIAL.
            ASSIGN lt_shared[ CONV i( lv_vtxt ) + 1 ] TO FIELD-SYMBOL(<lv_ss>).
            IF sy-subrc = 0.
              lv_val = <lv_ss>.
            ENDIF.
          ENDIF.
        WHEN OTHERS.
          CLEAR lv_vtxt.
          FIND PCRE `(?s)<v[^>]*>(.*?)</v>` IN lv_inner SUBMATCHES lv_vtxt.
          IF sy-subrc = 0.
            lv_val = xml_unescape( lv_vtxt ).
          ENDIF.
      ENDCASE.

      IF lv_val IS NOT INITIAL.
        APPEND VALUE #( row = CONV i( lv_digits )
                        col = col_index( lv_letters )
                        val = lv_val ) TO lt_cells.
      ENDIF.
    ENDLOOP.

    " Matriz alinhada pelo número da linha (linhas vazias ficam vazias)
    DATA lv_max_row TYPE i.
    LOOP AT lt_cells INTO DATA(ls_cell).
      IF ls_cell-row > lv_max_row.
        lv_max_row = ls_cell-row.
      ENDIF.
    ENDLOOP.
    IF lv_max_row > 5000.
      lv_max_row = 5000.
    ENDIF.
    DO lv_max_row TIMES.
      APPEND INITIAL LINE TO et_matrix.
    ENDDO.

    LOOP AT lt_cells INTO ls_cell WHERE row >= 1 AND row <= lv_max_row AND col >= 1.
      ASSIGN et_matrix[ ls_cell-row ] TO FIELD-SYMBOL(<lt_row>).
      WHILE lines( <lt_row> ) < ls_cell-col.
        APPEND `` TO <lt_row>.
      ENDWHILE.
      <lt_row>[ ls_cell-col ] = ls_cell-val.
    ENDLOOP.
  ENDMETHOD.


  METHOD split_line.
    " Campos entre aspas podem conter o separador; "" dentro de aspas é uma aspa.
    DATA lv_cur  TYPE string.
    DATA lv_in_q TYPE abap_boolean.
    DATA lv_ch   TYPE string.
    DATA lv_nxt  TYPE string.
    DATA lv_i    TYPE i.

    DATA(lv_len) = strlen( iv_line ).

    WHILE lv_i < lv_len.
      lv_ch = substring( val = iv_line off = lv_i len = 1 ).

      IF lv_in_q = abap_true.
        IF lv_ch = `"`.
          CLEAR lv_nxt.
          IF lv_i + 1 < lv_len.
            lv_nxt = substring( val = iv_line off = lv_i + 1 len = 1 ).
          ENDIF.
          IF lv_nxt = `"`.
            lv_cur = lv_cur && `"`.
            lv_i = lv_i + 1.
          ELSE.
            lv_in_q = abap_false.
          ENDIF.
        ELSE.
          lv_cur = lv_cur && lv_ch.
        ENDIF.

      ELSEIF lv_ch = `"`.
        lv_in_q = abap_true.

      ELSEIF lv_ch = iv_delim.
        APPEND lv_cur TO rt_fields.
        CLEAR lv_cur.

      ELSE.
        lv_cur = lv_cur && lv_ch.
      ENDIF.

      lv_i = lv_i + 1.
    ENDWHILE.

    APPEND lv_cur TO rt_fields.
  ENDMETHOD.


  METHOD build_rows.
    CLEAR: et_headers, et_rows.

    DATA lv_header_found TYPE abap_boolean.
    DATA lv_row_no       TYPE i.
    DATA lv_empty        TYPE abap_boolean.
    DATA lv_idx          TYPE i.
    DATA lv_val          TYPE string.
    DATA ls_row          TYPE ty_row.
    DATA lv_field        TYPE string.
    DATA lv_header       TYPE string.

    LOOP AT it_matrix INTO DATA(lt_fields).
      lv_row_no = sy-tabix.

      lv_empty = abap_true.
      LOOP AT lt_fields INTO lv_field.
        lv_val = condense( lv_field ).
        IF lv_val IS NOT INITIAL.
          lv_empty = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_empty = abap_true.
        CONTINUE.
      ENDIF.

      IF lv_header_found = abap_false.
        lv_header_found = abap_true.
        LOOP AT lt_fields INTO lv_field.
          APPEND to_lower( condense( lv_field ) ) TO et_headers.
        ENDLOOP.
        CONTINUE.
      ENDIF.

      CLEAR ls_row.
      ls_row-row_no = lv_row_no.

      lv_idx = 0.
      LOOP AT et_headers INTO lv_header.
        lv_idx = lv_idx + 1.
        IF lv_header IS INITIAL.
          CONTINUE.
        ENDIF.
        CLEAR lv_val.
        IF lv_idx <= lines( lt_fields ).
          lv_val = lt_fields[ lv_idx ].
        ENDIF.
        APPEND VALUE #( col = lv_header val = lv_val ) TO ls_row-cells.
      ENDLOOP.

      APPEND ls_row TO et_rows.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
