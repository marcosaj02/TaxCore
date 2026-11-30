CLASS zcl_txo_auth_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_auth_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    out->write( |Verificação real ativa (AUTH_ENFORCE)? { zcl_txo_auth=>is_enforced( ) } (esperado: vazio = desligada)| ).
    out->write( |Exibir raiz 44838979 liberado? { zcl_txo_auth=>check_org( iv_actvt = '03' iv_root = `44838979` ) } (esperado X)| ).
    out->write( |Alterar, sem raiz, liberado? { zcl_txo_auth=>check_org( iv_actvt = '02' ) } (esperado X)| ).
    out->write( |Função EXPORT_SENS liberada? { zcl_txo_auth=>check_func( iv_func = `EXPORT_SENS` ) } (esperado X)| ).
  ENDMETHOD.

ENDCLASS.

