CLASS zcl_txo_rootchg_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out  TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_uuid TYPE sysuuid_x16.

    METHODS st
      RETURNING VALUE(rv_text) TYPE string.
    METHODS other_user.
    METHODS go_fix
      IMPORTING iv_t TYPE string iv_new TYPE string.
    METHODS go_approve.
ENDCLASS.


CLASS zcl_txo_rootchg_check IMPLEMENTATION.

  METHOD st.
    SELECT SINGLE status, cnpj, cnpj_root, cnpj_order FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO @DATA(ls_c).
    rv_text = |status { ls_c-status } cnpj { ls_c-cnpj } raiz { ls_c-cnpj_root } ordem { ls_c-cnpj_order }|.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_uuid AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD go_fix.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE correctCnpj FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off
                                          %param = VALUE #( NewCnpj = iv_new Reason = `mudanca de raiz` ) ) )
      FAILED DATA(f) REPORTED DATA(r).
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { lv_msg }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] OK: { st( ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD go_approve.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE approve FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off
                                      %param = VALUE #( Reason = `ok` ) ) )
      FAILED DATA(f) REPORTED DATA(r).
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[aprovar] RECUSADO: { lv_msg }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      DATA(lv_cm) = ``.
      LOOP AT cr-cnpj INTO DATA(ls_cr) WHERE %msg IS BOUND.
        lv_cm = lv_cm && ls_cr-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      mo_out->write( |[aprovar] { COND string( WHEN cf-cnpj IS NOT INITIAL THEN `FALHOU NO COMMIT: ` && lv_cm ELSE `OK: ` && st( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @mv_uuid UP TO 1 ROWS.
    ENDSELECT.
    SELECT * FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_cnpj0).
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_root0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap0).
    out->write( |Antes: { st( ) }| ).

    " Segunda raiz de teste, pelo proprio BO
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      CREATE FIELDS ( RootCnpj GroupName Description ProfileType ValidFrom )
      WITH VALUE #( ( %cid = 'R1' %is_draft = if_abap_behv=>mk-off RootCnpj = `TEST0001`
                      GroupName = `Raiz de teste` Description = `Teste` ProfileType = `PROP` ValidFrom = '20260101' ) )
      MAPPED DATA(mr) FAILED DATA(fr) REPORTED DATA(rr).
    COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cfr) REPORTED DATA(crr).
    out->write( |Raiz TEST0001 criada? { xsdbool( mr-root IS NOT INITIAL AND fr-root IS INITIAL AND cfr-root IS INITIAL ) }| ).
    UPDATE ztxo_root SET status = 'A' WHERE root_cnpj = 'TEST0001'.
    COMMIT WORK.

    DATA(lv_base)   = `TEST00010001`.
    DATA(lv_target) = lv_base && zcl_txo_cnpj=>compute_check_digits( lv_base ).
    DATA(lv_ghost)  = `ZZZZ99990001` && zcl_txo_cnpj=>compute_check_digits( `ZZZZ99990001` ).

    go_fix( iv_t = `raiz que nao existe   ` iv_new = lv_ghost ).
    go_fix( iv_t = `para a raiz TEST0001  ` iv_new = lv_target ).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND change_type = 'ROOT_CHANGE' AND status = 'P' INTO @DATA(lv_rc).
    out->write( |      solicitacoes ROOT_CHANGE pendentes: { lv_rc } (esperado 1)| ).
    other_user( ).
    go_approve( ).

    SELECT SINGLE root_uuid FROM ztxo_root WHERE root_cnpj = 'TEST0001' INTO @DATA(lv_new_root).
    SELECT SINGLE root_uuid FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_cnpj_root_uuid).
    out->write( |      CNPJ aponta para a nova raiz? { xsdbool( lv_new_root = lv_cnpj_root_uuid ) } (esperado X)| ).

    " Restaura
    MODIFY ztxo_cnpj FROM TABLE @lt_cnpj0.
    DELETE FROM ztxo_root WHERE root_cnpj = 'TEST0001'.
    DELETE FROM ztxo_approval WHERE object_uuid = @mv_uuid.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_root1).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap1).
    out->write( |Restaurado: { st( ) }; raizes { lv_root1 } (antes { lv_root0 }), solicitacoes { lv_ap1 } (antes { lv_ap0 })| ).
  ENDMETHOD.

ENDCLASS.

