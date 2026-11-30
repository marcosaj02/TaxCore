CLASS zcl_txo_codelist_clean DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_codelist_clean IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Limpeza pontual antes da carga oficial do CNAE (arquivos do IBGE).
    " Apaga SOMENTE as listas CNAE e ZZ_TESTE2, e só se as contagens forem as esperadas.
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = 'CNAE'      INTO @DATA(lv_cnae).
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = 'ZZ_TESTE2' INTO @DATA(lv_teste).
    SELECT COUNT( * ) FROM ztxo_codelist                               INTO @DATA(lv_total_antes).

    out->write( |ANTES - CNAE: { lv_cnae } / ZZ_TESTE2: { lv_teste } / Total: { lv_total_antes }| ).

    IF lv_cnae <> 1332 OR lv_teste <> 3.
      out->write( |ABORTADO: contagens diferentes do esperado (CNAE 1332 / ZZ_TESTE2 3). Nada foi apagado.| ).
      RETURN.
    ENDIF.

    DELETE FROM ztxo_codelist WHERE list_name = 'CNAE'.
    DATA(lv_del_cnae) = sy-dbcnt.
    DELETE FROM ztxo_codelist WHERE list_name = 'ZZ_TESTE2'.
    DATA(lv_del_teste) = sy-dbcnt.
    COMMIT WORK.

    SELECT COUNT( * ) FROM ztxo_codelist INTO @DATA(lv_total_depois).
    out->write( |APAGADOS - CNAE: { lv_del_cnae } | &&
                |ZZ_TESTE2: { lv_del_teste }| ).
    out->write( |DEPOIS - Total: { lv_total_depois }| ).
  ENDMETHOD.

ENDCLASS.
