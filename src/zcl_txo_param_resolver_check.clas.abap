CLASS zcl_txo_param_resolver_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS check
      IMPORTING io_out      TYPE REF TO if_oo_adt_classrun_out
                iv_title    TYPE string
                iv_code     TYPE string
                iv_cnpj     TYPE string
                iv_date     TYPE d OPTIONAL
                iv_found    TYPE abap_boolean
                iv_value    TYPE abap_boolean
                iv_scope    TYPE string.
ENDCLASS.


CLASS zcl_txo_param_resolver_check IMPLEMENTATION.

  METHOD check.
    DATA(ls_res) = zcl_txo_param_resolver=>resolve( iv_code = iv_code iv_cnpj = iv_cnpj iv_uf = `SP` iv_date = iv_date ).
    DATA(lv_ok) = xsdbool( ls_res-found = iv_found AND ls_res-value = iv_value AND ls_res-scope = iv_scope ).
    io_out->write( |[{ COND string( WHEN lv_ok = abap_true THEN `ok` ELSE `FALHOU` ) }] { iv_title }: | &&
                   |encontrado={ ls_res-found } valor={ ls_res-value } escopo={ ls_res-scope }| ).
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    check( io_out = out iv_title = `CNPJ 0147 em 15/11/2026 (parâmetro do CNPJ = TRUE)  ` iv_code = `ALLOW_IE_EXEMPT` iv_cnpj = `44838979000147` iv_date = '20261115' iv_found = abap_true  iv_value = abap_true  iv_scope = `CNPJ` ).
    check( io_out = out iv_title = `CNPJ 0147 em 01/06/2026 (antes do CNPJ: GLOBAL)    ` iv_code = `ALLOW_IE_EXEMPT` iv_cnpj = `44838979000147` iv_date = '20260601' iv_found = abap_true  iv_value = abap_false iv_scope = `GLOBAL` ).
    check( io_out = out iv_title = `CNPJ 0228 em 15/11/2026 (só existe GLOBAL = FALSE)  ` iv_code = `ALLOW_IE_EXEMPT` iv_cnpj = `44838979000228` iv_date = '20261115' iv_found = abap_true  iv_value = abap_false iv_scope = `GLOBAL` ).
    check( io_out = out iv_title = `Data anterior a todos os parâmetros (31/12/2025)    ` iv_code = `ALLOW_IE_EXEMPT` iv_cnpj = `44838979000147` iv_date = '20251231' iv_found = abap_false iv_value = abap_false iv_scope = `` ).
    check( io_out = out iv_title = `Código inexistente                                  ` iv_code = `NAO_EXISTE`      iv_cnpj = `44838979000147` iv_date = '20261115' iv_found = abap_false iv_value = abap_false iv_scope = `` ).
    check( io_out = out iv_title = `Sem data (usa hoje) para o CNPJ 0147               ` iv_code = `allow_ie_exempt` iv_cnpj = `44838979000147`                    iv_found = abap_true  iv_value = abap_true  iv_scope = `CNPJ` ).
  ENDMETHOD.

ENDCLASS.

