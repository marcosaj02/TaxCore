CLASS zcl_txo_del_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_del_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_c0).
    out->write( |Empresas antes: { lv_c0 }| ).

    " 1) cria Z950 e exclui (sem referências: deve excluir)
    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      CREATE FIELDS ( CompanyCode CompanyName Country Currency ChartOfAccounts ValidFrom )
      WITH VALUE #( ( %cid = 'D1' %is_draft = if_abap_behv=>mk-off CompanyCode = `Z950` CompanyName = `Empresa a excluir`
                      Country = `BRA` Currency = `BRL` ChartOfAccounts = `CAB` ValidFrom = '20260101' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT SINGLE comp_uuid FROM ztxo_comp WHERE company_code = 'Z950' INTO @DATA(lv_new).
    out->write( |Z950 criada: { xsdbool( sy-subrc = 0 ) }; motivo da trava: [{ zcl_txo_del_guard=>reason( iv_entity = 'COMP' iv_uuid = lv_new ) }]| ).

    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      DELETE FROM VALUE #( ( CompUuid = lv_new %is_draft = if_abap_behv=>mk-off ) )
      FAILED DATA(fd) REPORTED DATA(rd).
    IF fd-comp IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Excluir Z950: RECUSADO (inesperado)| ).
    ELSE.
      COMMIT ENTITIES.
      SELECT COUNT( * ) FROM ztxo_comp WHERE company_code = 'Z950' INTO @DATA(lv_z).
      out->write( |Excluir Z950: OK, restam { lv_z } registros (esperado 0)| ).
    ENDIF.

    " 2) tenta excluir T001 (em uso por centro, vinculos): deve recusar
    SELECT SINGLE comp_uuid FROM ztxo_comp WHERE company_code = 'T001' INTO @DATA(lv_t1).
    out->write( |T001 motivo da trava: [{ zcl_txo_del_guard=>reason( iv_entity = 'COMP' iv_uuid = lv_t1 ) }]| ).
    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      DELETE FROM VALUE #( ( CompUuid = lv_t1 %is_draft = if_abap_behv=>mk-off ) )
      FAILED DATA(fd2) REPORTED DATA(rd2).
    IF fd2-comp IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Excluir T001: RECUSADO (esperado)| ).
    ELSE.
      ROLLBACK ENTITIES.
      out->write( |Excluir T001: NAO FOI RECUSADO (problema)| ).
    ENDIF.

    " 3) T003 (nao usada) continua la
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_c1).
    out->write( |Empresas depois: { lv_c1 } (antes { lv_c0 })| ).
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
  ENDMETHOD.

ENDCLASS.

