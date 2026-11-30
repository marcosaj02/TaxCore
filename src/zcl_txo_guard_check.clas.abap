CLASS zcl_txo_guard_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_guard_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Só consulta as regras de exclusão; não exclui nada.
    SELECT SINGLE root_uuid FROM ztxo_root INTO @DATA(lv_root).
    out->write( |Raiz (tem CNPJ): [{ zcl_txo_del_guard=>reason( iv_entity = 'ROOT' iv_uuid = lv_root ) }]| ).

    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147' INTO @DATA(lv_a).
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @lv_a INTO @DATA(lv_as).
    out->write( |CNPJ 0147 (status { lv_as }): [{ zcl_txo_del_guard=>reason( iv_entity = 'CNPJ' iv_uuid = lv_a ) }]| ).

    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @DATA(lv_n).
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @lv_n INTO @DATA(lv_ns).
    out->write( |CNPJ 0228 (status { lv_ns }): [{ zcl_txo_del_guard=>reason( iv_entity = 'CNPJ' iv_uuid = lv_n ) }]| ).

    SELECT SINGLE plant_uuid FROM ztxo_plant WHERE plant = '0001' INTO @DATA(lv_p).
    out->write( |Centro 0001: [{ zcl_txo_del_guard=>reason( iv_entity = 'PLANT' iv_uuid = lv_p ) }]| ).

    SELECT SINGLE cctr_uuid FROM ztxo_cctr WHERE cost_center = '123456789' INTO @DATA(lv_c).
    out->write( |Centro de custo 123456789: [{ zcl_txo_del_guard=>reason( iv_entity = 'CCTR' iv_uuid = lv_c ) }]| ).

    SELECT SINGLE glac_uuid FROM ztxo_glac WHERE chart_of_accounts = 'SPED' INTO @DATA(lv_g).
    out->write( |Conta SPED: [{ zcl_txo_del_guard=>reason( iv_entity = 'GLAC' iv_uuid = lv_g ) }]| ).

    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'SP' INTO @DATA(lv_r).
    out->write( |Regiao SP (usada em IE): [{ zcl_txo_del_guard=>reason( iv_entity = 'REGION' iv_uuid = lv_r ) }]| ).

    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'AM' INTO @DATA(lv_r2).
    out->write( |Regiao AM (sem uso): [{ zcl_txo_del_guard=>reason( iv_entity = 'REGION' iv_uuid = lv_r2 ) }]| ).

    SELECT SINGLE par_uuid FROM ztxo_param WHERE param_code = 'ALLOW_IE_EXEMPT' INTO @DATA(lv_pa).
    out->write( |Parametro ALLOW_IE_EXEMPT (nao critico): [{ zcl_txo_del_guard=>reason( iv_entity = 'PARAM' iv_uuid = lv_pa ) }]| ).
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'TAX_REGIME' AND code = '02' INTO @DATA(lv_k1).
    out->write( |ORG-VAL-042 TAX_REGIME 02 (usado pelo CNPJ 0147): [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_k1 ) }]| ).
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'LEGAL_NATURE' AND code = '1309' INTO @DATA(lv_k2).
    out->write( |ORG-VAL-042 LEGAL_NATURE 1309 (usado): [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_k2 ) }]| ).
    SELECT cl_uuid FROM ztxo_codelist WHERE list_name = 'TAX_REGIME' AND code <> '02' INTO @DATA(lv_k3) UP TO 1 ROWS.
    ENDSELECT.
    out->write( |ORG-VAL-042 outro TAX_REGIME (sem uso): [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_k3 ) }] (vazio = pode)| ).
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'LEDGER' INTO @DATA(lv_k4).
    out->write( |ORG-VAL-042 LEDGER 0L (sem vinculo salvo): [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_k4 ) }] (vazio = pode)| ).
  ENDMETHOD.

ENDCLASS.

