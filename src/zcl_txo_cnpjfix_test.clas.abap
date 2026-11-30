CLASS zcl_txo_cnpjfix_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out  TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_uuid TYPE sysuuid_x16.

    METHODS state
      RETURNING VALUE(rv_text) TYPE string.
    METHODS fix
      IMPORTING iv_t TYPE string iv_new TYPE string iv_reason TYPE string.
    METHODS approve
      IMPORTING iv_t TYPE string.
    METHODS other_user.
ENDCLASS.


CLASS zcl_txo_cnpjfix_test IMPLEMENTATION.

  METHOD state.
    SELECT SINGLE status, cnpj, cnpj_root, cnpj_order, is_hq FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO @DATA(ls_c).
    rv_text = |status { ls_c-status } cnpj { ls_c-cnpj } raiz { ls_c-cnpj_root } ordem { ls_c-cnpj_order } matriz { ls_c-is_hq }|.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_uuid AND status = 'P'.
  ENDMETHOD.

  METHOD fix.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE correctCnpj FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off
                                          %param = VALUE #( NewCnpj = iv_new Reason = iv_reason ) ) )
      FAILED DATA(f) REPORTED DATA(r).
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `ação desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-cnpj IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: ` && state( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD approve.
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
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `ação desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-cnpj IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: ` && state( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228'
      ORDER BY valid_from DESCENDING INTO @mv_uuid UP TO 1 ROWS.
    ENDSELECT.
    SELECT * FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_cnpj0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr0).
    UPDATE ztxo_cnpj SET status = 'N' WHERE cnpj_uuid = @mv_uuid.
    out->write( |Antes: { state( ) }| ).

    DATA(lv_base)  = `448389790003`.
    DATA(lv_good)  = lv_base && zcl_txo_cnpj=>compute_check_digits( lv_base ).
    DATA(lv_dv)    = zcl_txo_cnpj=>compute_check_digits( lv_base ).
    DATA(lv_bad)   = lv_base && COND string( WHEN lv_dv = `00` THEN `11` ELSE `00` ).
    DATA(lv_other) = `112223330001` && zcl_txo_cnpj=>compute_check_digits( `112223330001` ).
    out->write( |CNPJ novo para o teste: { lv_good }| ).

    fix( iv_t = `sem motivo                 ` iv_new = lv_good  iv_reason = `` ).
    fix( iv_t = `dígito verificador errado  ` iv_new = lv_bad   iv_reason = `erro de digitação` ).
    fix( iv_t = `raiz diferente             ` iv_new = lv_other iv_reason = `erro de digitação` ).
    fix( iv_t = `igual ao atual             ` iv_new = `44838979000228` iv_reason = `erro de digitação` ).
    fix( iv_t = `já cadastrado (0147)       ` iv_new = `44838979000147` iv_reason = `erro de digitação` ).
    fix( iv_t = `correção válida            ` iv_new = lv_good  iv_reason = `erro de digitação` ).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'P' AND change_type = 'CNPJ_CHANGE' INTO @DATA(lv_p).
    out->write( |      solicitações CNPJ_CHANGE pendentes: { lv_p }; número ainda é o antigo? { state( ) }| ).

    approve( iv_t = `aprovar a própria solicitação` ).
    other_user( ).
    approve( iv_t = `aprovar (solicitante outro)   ` ).

    " Restaura o que existia antes
    MODIFY ztxo_cnpj FROM TABLE @lt_cnpj0.
    DELETE FROM ztxo_approval WHERE object_uuid = @mv_uuid AND requested_at >= @lv_since.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr1).
    out->write( |Restaurado: { state( ) }; solicitações { lv_appr1 } (antes { lv_appr0 })| ).
  ENDMETHOD.

ENDCLASS.

