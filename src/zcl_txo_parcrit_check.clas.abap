CLASS zcl_txo_parcrit_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.

    METHODS code_item
      IMPORTING iv_list TYPE string iv_code TYPE string.
    METHODS new_param
      IMPORTING iv_scope TYPE string iv_key TYPE string iv_code TYPE string iv_from TYPE d
      RETURNING VALUE(rv_uuid) TYPE sysuuid_x16.
    METHODS par_status
      IMPORTING iv_uuid TYPE sysuuid_x16
      RETURNING VALUE(rv_status) TYPE string.
    METHODS other_user
      IMPORTING iv_uuid TYPE sysuuid_x16.
    METHODS go
      IMPORTING iv_t TYPE string iv_op TYPE string iv_uuid TYPE sysuuid_x16 iv_reason TYPE string OPTIONAL.
ENDCLASS.


CLASS zcl_txo_parcrit_check IMPLEMENTATION.

  METHOD code_item.
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      CREATE FIELDS ( ListName Code Description )
      WITH VALUE #( ( %cid = 'L1' %is_draft = if_abap_behv=>mk-off ListName = iv_list Code = iv_code Description = `item de teste` ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_codelist FAILED DATA(cf) REPORTED DATA(cr).
    IF m-codelist IS INITIAL OR f-codelist IS NOT INITIAL OR cf-codelist IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |lista { iv_list }/{ iv_code }: nao gravou| ).
    ENDIF.
  ENDMETHOD.

  METHOD new_param.
    MODIFY ENTITIES OF zr_txo_param ENTITY Param
      CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom )
      WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off ScopeType = iv_scope ScopeKey = iv_key
                      ParamCode = iv_code ParamValue = `TRUE` DataType = `B` ValidFrom = iv_from ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_param FAILED DATA(cf) REPORTED DATA(cr).
    IF m-param IS INITIAL OR f-param IS NOT INITIAL OR cf-param IS NOT INITIAL.
      DATA(lv_msg) = ``.
      LOOP AT cr-param INTO DATA(ls_r) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      ROLLBACK ENTITIES.
      mo_out->write( |parametro { iv_code }: nao gravou: { lv_msg }| ).
      RETURN.
    ENDIF.
    rv_uuid = m-param[ 1 ]-ParUuid.
  ENDMETHOD.

  METHOD par_status.
    SELECT SINGLE status FROM ztxo_param WHERE par_uuid = @iv_uuid INTO @DATA(lv_s).
    rv_status = lv_s.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @iv_uuid AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD go.
    DATA(ls_param) = VALUE za_txo_reason( Reason = iv_reason ).
    CASE iv_op.
      WHEN 'REQUEST'.
        MODIFY ENTITIES OF zr_txo_param ENTITY Param
          EXECUTE requestApproval FROM VALUE #( ( ParUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_param ENTITY Param
          EXECUTE approve FROM VALUE #( ( ParUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_param ENTITY Param
          EXECUTE reject FROM VALUE #( ( ParUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
    ENDCASE.
    DATA(lv_msg) = ``.
    LOOP AT r-param INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-param IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `acao desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_param FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-param IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: status ` && par_status( iv_uuid ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_par0).
    SELECT COUNT( * ) FROM ztxo_codelist INTO @DATA(lv_cl0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap0).

    out->write( |AUTH_ENFORCE e critico por padrao? { zcl_txo_status=>is_critical_param( `AUTH_ENFORCE` ) } (esperado X)| ).
    out->write( |ALLOW_IE_EXEMPT e critico? { zcl_txo_status=>is_critical_param( `ALLOW_IE_EXEMPT` ) } (esperado vazio)| ).

    code_item( iv_list = `PARAM_CODE`     iv_code = `ZTEST_CRIT` ).
    code_item( iv_list = `PARAM_CRITICAL` iv_code = `ZTEST_CRIT` ).
    out->write( |ZTEST_CRIT critico agora? { zcl_txo_status=>is_critical_param( `ZTEST_CRIT` ) } (esperado X)| ).

    DATA(lv_crit) = new_param( iv_scope = `GLOBAL` iv_key = `` iv_code = `ZTEST_CRIT` iv_from = '20260101' ).
    DATA(lv_norm) = new_param( iv_scope = `ROOT` iv_key = `44838979` iv_code = `ALLOW_IE_EXEMPT` iv_from = '20260201' ).
    out->write( |Parametro critico nasce com status { par_status( lv_crit ) } (esperado N); nao critico nasce { par_status( lv_norm ) } (esperado A)| ).
    out->write( |Valor do critico enquanto pendente: { zcl_txo_param_resolver=>get_boolean( iv_code = `ZTEST_CRIT` iv_cnpj = `` ) } (esperado vazio: nao vale)| ).

    go( iv_t = `aprovar sem solicitar   ` iv_op = 'APPROVE' iv_uuid = lv_crit ).
    go( iv_t = `solicitar aprovacao     ` iv_op = 'REQUEST' iv_uuid = lv_crit iv_reason = `ativar parametro` ).
    out->write( |Valor do critico em aprovacao: { zcl_txo_param_resolver=>get_boolean( iv_code = `ZTEST_CRIT` iv_cnpj = `` ) } (esperado vazio)| ).
    go( iv_t = `aprovar a propria       ` iv_op = 'APPROVE' iv_uuid = lv_crit ).
    other_user( lv_crit ).
    go( iv_t = `rejeitar sem comentario ` iv_op = 'REJECT' iv_uuid = lv_crit ).
    go( iv_t = `rejeitar com comentario ` iv_op = 'REJECT' iv_uuid = lv_crit iv_reason = `nao procede` ).
    go( iv_t = `solicitar de novo       ` iv_op = 'REQUEST' iv_uuid = lv_crit iv_reason = `ativar parametro` ).
    other_user( lv_crit ).
    go( iv_t = `aprovar (outro usuario) ` iv_op = 'APPROVE' iv_uuid = lv_crit iv_reason = `ok` ).
    out->write( |Valor do critico depois de aprovado: { zcl_txo_param_resolver=>get_boolean( iv_code = `ZTEST_CRIT` iv_cnpj = `` ) } (esperado X)| ).

    " Limpeza
    DELETE FROM ztxo_param WHERE param_code = 'ZTEST_CRIT'.
    DELETE FROM ztxo_param WHERE scope_type = 'ROOT' AND scope_key = '44838979' AND param_code = 'ALLOW_IE_EXEMPT'.
    DELETE FROM ztxo_codelist WHERE code = 'ZTEST_CRIT'.
    DELETE FROM ztxo_approval WHERE object_type = 'PARAM'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_par1).
    SELECT COUNT( * ) FROM ztxo_codelist INTO @DATA(lv_cl1).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap1).
    out->write( |Restaurado: parametros { lv_par1 } (antes { lv_par0 }), listas { lv_cl1 } (antes { lv_cl0 }), solicitacoes { lv_ap1 } (antes { lv_ap0 })| ).
  ENDMETHOD.

ENDCLASS.

