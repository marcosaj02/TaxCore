CLASS zcl_txo_load_diag1 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_load_diag1 IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    SELECT file_name, file_type, mime_type, file_content
      FROM ztxo_upljob
      WHERE file_name LIKE 'Teste_Carga%'
      ORDER BY created_at
      INTO TABLE @DATA(lt_jobs).

    LOOP AT lt_jobs INTO DATA(ls_job).
      out->write( |=== { ls_job-file_name } | && |tipo { ls_job-file_type } | && |{ xstrlen( ls_job-file_content ) } bytes ===| ).

      zcl_txo_load_parser=>parse( EXPORTING iv_content   = ls_job-file_content
                                            iv_file_type = CONV string( ls_job-file_type )
                                  IMPORTING et_headers   = DATA(lt_headers)
                                            et_rows      = DATA(lt_rows)
                                            ev_error     = DATA(lv_error) ).

      out->write( |erro do leitor: [{ lv_error }]| ).
      out->write( |colunas no cabeçalho: { lines( lt_headers ) }| ).
      DATA(lv_cols) = ``.
      LOOP AT lt_headers INTO DATA(lv_h).
        lv_cols = lv_cols && |[{ lv_h }]|.
      ENDLOOP.
      out->write( |cabeçalho lido: { lv_cols }| ).
      out->write( |linhas de dados: { lines( lt_rows ) }| ).
      LOOP AT lt_rows INTO DATA(ls_row).
        DATA(lv_line) = ``.
        LOOP AT ls_row-cells INTO DATA(ls_cell).
          lv_line = lv_line && |{ ls_cell-col }=[{ ls_cell-val }] |.
        ENDLOOP.
        out->write( |  linha { ls_row-row_no }: { lv_line }| ).
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

