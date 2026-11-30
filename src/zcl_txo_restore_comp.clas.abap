CLASS zcl_txo_restore_comp DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_restore_comp IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Recria as empresas T001 e T002 da carga de teste do usuário (apagadas por engano
    " pela limpeza de um autoteste). Só cria o que falta.
    DATA lt_new TYPE TABLE FOR CREATE zr_txo_comp.

    SELECT company_code FROM ztxo_comp WHERE company_code IN ( 'T001', 'T002', 'T003' ) INTO TABLE @DATA(lt_have).

    IF NOT line_exists( lt_have[ company_code = 'T001' ] ).
      APPEND VALUE #( %is_draft = if_abap_behv=>mk-off %cid = 'R1' CompanyCode = `T001` CompanyName = `Empresa de teste A` Country = `BRA`
                      Currency = `BRL` ChartOfAccounts = `CAB` ValidFrom = '20260101' ) TO lt_new.
    ENDIF.
    IF NOT line_exists( lt_have[ company_code = 'T002' ] ).
      APPEND VALUE #( %is_draft = if_abap_behv=>mk-off %cid = 'R2' CompanyCode = `T002` CompanyName = `Empresa de teste B` Country = `BRA`
                      Currency = `BRL` ChartOfAccounts = `CAB` ValidFrom = '20260101' ) TO lt_new.
    ENDIF.

    IF lt_new IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
        CREATE FIELDS ( CompanyCode CompanyName Country Currency ChartOfAccounts ValidFrom )
        WITH lt_new
        MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
      COMMIT ENTITIES RESPONSE OF zr_txo_comp FAILED DATA(cf) REPORTED DATA(cr).
      IF f-comp IS NOT INITIAL OR cf-comp IS NOT INITIAL.
        ROLLBACK ENTITIES.
        out->write( |Falhou ao recriar.| ).
        RETURN.
      ENDIF.
    ENDIF.

    SELECT company_code, company_name, status FROM ztxo_comp ORDER BY company_code INTO TABLE @DATA(lt_all).
    LOOP AT lt_all INTO DATA(ls_a).
      out->write( |{ ls_a-company_code } { ls_a-company_name } status { ls_a-status }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

