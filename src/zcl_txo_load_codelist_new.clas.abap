CLASS zcl_txo_load_codelist_new DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.

CLASS zcl_txo_load_codelist_new IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    DATA lt_cnae TYPE TABLE OF ztxo_codelist.
    DATA lt_ibge TYPE TABLE OF ztxo_codelist.
    DATA lv_total TYPE i.

    out->write( |=== CARGA CNAE E IBGE - 2026/11/25 === | ).
    out->write( | | ).

    " Verificar estado anterior
    SELECT COUNT( * ) FROM ztxo_codelist INTO @lv_total.
    out->write( |Total de registros antes: { lv_total }| ).
    out->write( | | ).

    " Limpar dados antigos
    out->write( |=== LIMPANDO LISTAS ANTIGAS === | ).
    DELETE FROM ztxo_codelist WHERE list_name IN ( 'CNAE', 'IBGE_MUN' ).
    COMMIT WORK.
    out->write( |Registros removidos| ).
    out->write( | | ).

    " Carga CNAE
    out->write( |=== CARREGANDO CNAE (1332 registros) === | ).


    " Chunk 1
    lt_cnae = VALUE #(
      ( list_name = 'CNAE' code = '111301' description = 'CULTIVO DE ARROZ' )
      ( list_name = 'CNAE' code = '111302' description = 'CULTIVO DE MILHO' )
      ( list_name = 'CNAE' code = '111303' description = 'CULTIVO DE TRIGO' )
      ( list_name = 'CNAE' code = '111399' description = 'CULTIVO DE OUTROS CEREAIS NÃO ESPECIFICADOS ANTERIORMENTE' )
      ( list_name = 'CNAE' code = '112101' description = 'CULTIVO DE ALGODÃO HERBÁCEO' )
      ( list_name = 'CNAE' code = '112102' description = 'CULTIVO DE JUTA' )
      ( list_name = 'CNAE' code = '112199' description = 'CULTIVO DE OUTRAS FIBRAS DE LAVOURA TEMPORÁRIA NÃO ESPECIFICADAS ANTERIORMENTE' )
      ( list_name = 'CNAE' code = '113000' description = 'CULTIVO DE CANA DE AÇÚCAR' )
      ( list_name = 'CNAE' code = '114800' description = 'CULTIVO DE FUMO' )
      ( list_name = 'CNAE' code = '115600' description = 'CULTIVO DE SOJA' )
      ( list_name = 'CNAE' code = '116401' description = 'CULTIVO DE AMENDOIM' )
      ( list_name = 'CNAE' code = '116402' description = 'CULTIVO DE GIRASSOL' )
      ( list_name = 'CNAE' code = '116403' description = 'CULTIVO DE MAMONA' )
      ( list_name = 'CNAE' code = '116499' description = 'CULTIVO DE OUTRAS OLEAGINOSAS DE LAVOURA TEMPORÁRIA NÃO ESPECIFICADAS ANTERIORMENTE' )
      ( list_name = 'CNAE' code = '119901' description = 'CULTIVO DE ABACAXI' )
      ( list_name = 'CNAE' code = '119902' description = 'CULTIVO DE ALHO' )
      ( list_name = 'CNAE' code = '119903' description = 'CULTIVO DE BATATA INGLESA' )
      ( list_name = 'CNAE' code = '119904' description = 'CULTIVO DE CEBOLA' )
      ( list_name = 'CNAE' code = '119905' description = 'CULTIVO DE FEIJÃO' )
      ( list_name = 'CNAE' code = '119906' description = 'CULTIVO DE MANDIOCA' )
    ).
    INSERT ztxo_codelist FROM TABLE @lt_cnae.
    COMMIT WORK.

  ENDMETHOD.
ENDCLASS.
