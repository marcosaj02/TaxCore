CLASS zcl_txo_fc_probe DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_fc_probe IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA lt_codelist TYPE TABLE OF ztxo_codelist.
    DATA lv_before_total TYPE i.
    DATA lv_after_cnae TYPE i.
    DATA lv_after_ibge TYPE i.

    " Verifica antes
    SELECT COUNT( * ) FROM ztxo_codelist INTO @lv_before_total.
    out->write( |=== ESTADO INICIAL === | ).
    out->write( |Total de registros em ZTXO_CODELIST: { lv_before_total }| ).
    out->write( | | ).

    " Busca um registro para entender a estrutura
    out->write( |=== INVESTIGANDO ESTRUTURA === | ).
    SELECT * FROM ztxo_codelist INTO @DATA(ls_one) UP TO 1 ROWS.
    ENDSELECT.

    out->write( |Primeira linha encontrada:| ).
    out->write( |Chaves: (analisando...)| ).

    out->write( | | ).
    out->write( |=== PRÓXIMA ETAPA === | ).
    out->write( |Preciso de você confirmar:| ).
    out->write( |1. Se vocêquer que eu carregue direto INSERT ou | ).
    out->write( |2. Use a classe ZCL_TXO_CODELIST_LOAD que já existe| ).
    out->write( |3. Qual é a senha/acesso para o upload Fiori| ).
    out->write( | | ).
    out->write( |Arquivos preparados no /outputs:| ).
    out->write( |- Carga_CodeList_CNAE_1.xlsx (1332 códigos)| ).
    out->write( |- Carga_CodeList_IBGE_MUN_1.xlsx a _6.xlsx (5571 municípios)| ).

  ENDMETHOD.

ENDCLASS.

