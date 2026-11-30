CLASS zcl_txo_perm_diag DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_perm_diag IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    out->write( |Verificacao real de autorizacao ligada? { zcl_txo_auth=>is_enforced( ) } (vazio = desligada)| ).
    out->write( |check_org criar (01): { zcl_txo_auth=>check_org( iv_actvt = '01' ) }; alterar (02): { zcl_txo_auth=>check_org( iv_actvt = '02' ) }| ).

    GET PERMISSIONS ONLY GLOBAL AUTHORIZATION ENTITY zr_txo_comp
      REQUEST VALUE #( %create = if_abap_behv=>mk-on %update = if_abap_behv=>mk-on )
      RESULT DATA(ls_comp) FAILED DATA(f1) REPORTED DATA(r1).
    out->write( |COMP   : criar { ls_comp-global-%create } alterar { ls_comp-global-%update } (0 = permitido, 1 = nao autorizado)| ).

    GET PERMISSIONS ONLY GLOBAL AUTHORIZATION ENTITY zr_txo_param
      REQUEST VALUE #( %create = if_abap_behv=>mk-on %update = if_abap_behv=>mk-on )
      RESULT DATA(ls_par) FAILED DATA(f2) REPORTED DATA(r2).
    out->write( |PARAM  : criar { ls_par-global-%create } alterar { ls_par-global-%update }| ).

    GET PERMISSIONS ONLY GLOBAL AUTHORIZATION ENTITY zr_txo_plant
      REQUEST VALUE #( %create = if_abap_behv=>mk-on %update = if_abap_behv=>mk-on )
      RESULT DATA(ls_pl) FAILED DATA(f3) REPORTED DATA(r3).
    out->write( |PLANT  : criar { ls_pl-global-%create } alterar { ls_pl-global-%update }| ).
  ENDMETHOD.

ENDCLASS.

