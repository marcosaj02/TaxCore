CLASS zcl_txo_status_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out  TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_cnpj TYPE sysuuid_x16.
    DATA mt_ie   TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    METHODS status_row
      RETURNING VALUE(rv_text) TYPE string.
    METHODS add_ie
      IMPORTING iv_t TYPE string iv_uf TYPE string.
ENDCLASS.


CLASS zcl_txo_status_check IMPLEMENTATION.

  METHOD status_row.
    rv_text = |ROOT { zcl_txo_status=>initial( 'ROOT' ) } CNPJ { zcl_txo_status=>initial( 'CNPJ' ) }|
           && | IE { zcl_txo_status=>initial( 'IE' ) } IM { zcl_txo_status=>initial( 'IM' ) }|
           && | ADDR { zcl_txo_status=>initial( 'ADDR' ) } SIGNAT { zcl_txo_status=>initial( 'SIGNAT' ) }|.
  ENDMETHOD.

  METHOD add_ie.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg IsExempt ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_cnpj %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = iv_uf IsExempt = `X`
                                           ValidFrom = '20261101' ValidTo = '20991231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    IF m-ie IS INITIAL OR f-ie IS NOT INITIAL OR cf-ie IS NOT INITIAL.
      ROLLBACK ENTITIES.
      DATA(lv_why) = ``.
      LOOP AT cr-ie INTO DATA(ls_why) WHERE %msg IS BOUND.
        lv_why = lv_why && ls_why-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      LOOP AT cr-cnpj INTO DATA(ls_why2) WHERE %msg IS BOUND.
        lv_why = lv_why && ls_why2-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      mo_out->write( |[{ iv_t }] nao gravou: { lv_why }| ).
      RETURN.
    ENDIF.
    DATA(lv_ie) = m-ie[ 1 ]-IeUuid.
    APPEND lv_ie TO mt_ie.
    SELECT SINGLE status FROM ztxo_ie WHERE ie_uuid = @lv_ie INTO @DATA(lv_st).
    mo_out->write( |[{ iv_t }] IE criada com status { lv_st }| ).
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).
    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @mv_cnpj UP TO 1 ROWS.
    ENDSELECT.
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_ie0).
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_par0).

    out->write( |Sem parametro (padrao da ET): { status_row( ) }| ).
    add_ie( iv_t = `IE sem parametro (esperado A)` iv_uf = `PR` ).

    MODIFY ENTITIES OF zr_txo_param ENTITY Param
      CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom )
      WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off ScopeType = `GLOBAL`
                      ParamCode = `REQUIRE_APPROVAL_ON_ACTIVATE` ParamValue = `ROOT,CNPJ,IE` DataType = `S`
                      ValidFrom = '20260101' ) )
      MAPPED DATA(mp) FAILED DATA(fp) REPORTED DATA(rp).
    COMMIT ENTITIES RESPONSE OF zr_txo_param FAILED DATA(cfp) REPORTED DATA(crp).
    IF mp-param IS INITIAL OR fp-param IS NOT INITIAL OR cfp-param IS NOT INITIAL.
      DATA(lv_msg) = ``.
      LOOP AT crp-param INTO DATA(ls_r) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      out->write( |Parametro recusado: { lv_msg }| ).
      ROLLBACK ENTITIES.
    ELSE.
      UPDATE ztxo_param SET status = 'A' WHERE param_code = 'REQUIRE_APPROVAL_ON_ACTIVATE'.
      COMMIT WORK.
      out->write( |Com ROOT,CNPJ,IE: { status_row( ) }| ).
      add_ie( iv_t = `IE com IE na lista (esperado N)` iv_uf = `SC` ).
    ENDIF.

    LOOP AT mt_ie INTO DATA(lv_u).
      DELETE FROM ztxo_ie WHERE ie_uuid = @lv_u.
    ENDLOOP.
    DELETE FROM ztxo_param WHERE param_code = 'REQUIRE_APPROVAL_ON_ACTIVATE'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_ie1).
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_par1).
    out->write( |Depois da limpeza: IEs { lv_ie1 } (antes { lv_ie0 }), parametros { lv_par1 } (antes { lv_par0 })| ).
    out->write( |De volta ao padrao: { status_row( ) }| ).
  ENDMETHOD.

ENDCLASS.

