CLASS zcl_txo_load_tpl_gen DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    " (Re)gera e grava os modelos de todas as entidades com adaptador de carga.
    " Rodar de novo sempre que as colunas de uma entidade mudarem.
    CLASS-METHODS generate_all
      RETURNING VALUE(rv_count) TYPE i.
ENDCLASS.



CLASS ZCL_TXO_LOAD_TPL_GEN IMPLEMENTATION.


  METHOD generate_all.
    DATA(lt_entities) = VALUE string_table( ( `ROOT` ) ( `CNPJ` ) ( `IE` ) ( `IM` ) ( `ADDR` ) ( `SIGNAT` ) ( `PARAM` ) ( `COMP` ) ( `PLANT` ) ( `CCTR` ) ( `GLAC` ) ( `ORGMAP` ) ( `ACCLINK` ) ( `CODELIST` ) ).

    LOOP AT lt_entities INTO DATA(lv_entity).
      DATA(lv_xlsx) = zcl_txo_load_template=>build( lv_entity ).
      IF lv_xlsx IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(ls_row) = VALUE ztxo_loadtpl(
        entity_type  = lv_entity
        file_name    = |Modelo_Carga_{ lv_entity }.xlsx|
        mime_type    = `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`
        file_content = lv_xlsx
        generated_at = utclong_current( )
        generated_by = cl_abap_context_info=>get_user_technical_name( ) ).

      MODIFY ztxo_loadtpl FROM @ls_row.
      rv_count = rv_count + 1.
    ENDLOOP.

    COMMIT WORK.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA(lv_count) = generate_all( ).
    out->write( |Modelos gravados: { lv_count }| ).

    " Releitura: o modelo gerado precisa ser aceito pelo nosso leitor
    SELECT entity_type, file_name, file_content
      FROM ztxo_loadtpl
      ORDER BY entity_type
      INTO TABLE @DATA(lt_tpl).

    LOOP AT lt_tpl INTO DATA(ls_tpl).
      zcl_txo_load_parser=>parse( EXPORTING iv_content   = ls_tpl-file_content
                                            iv_file_type = `XLSX`
                                  IMPORTING et_headers   = DATA(lt_headers)
                                            et_rows      = DATA(lt_rows)
                                            ev_error     = DATA(lv_error) ).
      out->write( |--- { ls_tpl-entity_type }: { ls_tpl-file_name } ({ xstrlen( ls_tpl-file_content ) } bytes) ---| ).
      IF lv_error IS NOT INITIAL.
        out->write( |ERRO ao ler o modelo: { lv_error }| ).
        CONTINUE.
      ENDIF.
      DATA(lv_cols) = ``.
      LOOP AT lt_headers INTO DATA(lv_h) WHERE table_line IS NOT INITIAL.
        lv_cols = lv_cols && lv_h && ` | `.
      ENDLOOP.
      out->write( |Cabeçalho lido: { lv_cols }| ).
      out->write( |Linhas de dados: { lines( lt_rows ) } (esperado 0)| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
