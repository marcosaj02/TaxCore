CLASS zcl_txo_rootapp_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out  TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_uuid TYPE sysuuid_x16.

    METHODS st
      RETURNING VALUE(rv_status) TYPE string.
    METHODS go
      IMPORTING iv_t TYPE string iv_op TYPE string iv_reason TYPE string OPTIONAL.
    METHODS other_user.
    METHODS l1_other.
    METHODS cnpjs_to
      IMPORTING iv_status TYPE string.
ENDCLASS.


CLASS zcl_txo_rootapp_check IMPLEMENTATION.

  METHOD st.
    SELECT SINGLE status FROM ztxo_root WHERE root_uuid = @mv_uuid INTO @DATA(lv_s).
    rv_status = lv_s.
  ENDMETHOD.

  METHOD l1_other.
    SELECT appr_uuid, payload_json FROM ztxo_approval
      WHERE object_uuid = @mv_uuid AND status = 'P' INTO TABLE @DATA(lt_a).
    LOOP AT lt_a INTO DATA(ls_a).
      DATA(lv_new) = replace( val = ls_a-payload_json pcre = `"l1_by":"[^"]*"` with = `"l1_by":"OUTRO2"` occ = 0 ).
      UPDATE ztxo_approval SET payload_json = @lv_new WHERE appr_uuid = @ls_a-appr_uuid.
    ENDLOOP.
    COMMIT WORK.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_uuid AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD cnpjs_to.
    DATA lv_s TYPE c LENGTH 1.
    lv_s = iv_status.
    UPDATE ztxo_cnpj SET status = @lv_s WHERE root_uuid = @mv_uuid.
    COMMIT WORK.
  ENDMETHOD.

  METHOD go.
    DATA(lv_before) = st( ).
    DATA(ls_param) = VALUE za_txo_reason( Reason = iv_reason ).

    CASE iv_op.
      WHEN 'REQUEST'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE requestApproval FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVEL1'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE approveL1 FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE approve FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE reject FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'INACTIVATE'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE inactivate FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'REACTIVATE'.
        MODIFY ENTITIES OF zr_txo_root ENTITY Root
          EXECUTE reactivate FROM VALUE #( ( RootUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
    ENDCASE.

    DATA(lv_msg) = ``.
    LOOP AT r-root INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.

    IF f-root IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO ({ lv_before } fica { st( ) }): { COND string( WHEN lv_msg IS INITIAL THEN `acao desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cf) REPORTED DATA(cr).
      IF cf-root IS NOT INITIAL.
        ROLLBACK ENTITIES.
        mo_out->write( |[{ iv_t }] FALHOU NO COMMIT| ).
      ELSE.
        mo_out->write( |[{ iv_t }] OK: status { lv_before } -> { st( ) }| ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).

    SELECT root_uuid FROM ztxo_root WHERE root_cnpj = '44838979' INTO @mv_uuid UP TO 1 ROWS.
    ENDSELECT.
    SELECT * FROM ztxo_root WHERE root_uuid = @mv_uuid INTO TABLE @DATA(lt_root0).
    SELECT * FROM ztxo_cnpj WHERE root_uuid = @mv_uuid INTO TABLE @DATA(lt_cnpj0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr0).
    out->write( |Antes: raiz { st( ) }; CNPJs na raiz: { lines( lt_cnpj0 ) }| ).

    UPDATE ztxo_root SET status = 'N' WHERE root_uuid = @mv_uuid.
    COMMIT WORK.

    out->write( |--- Ativar ---| ).
    go( iv_t = `aprovar sem solicitar         ` iv_op = 'APPROVE' ).
    go( iv_t = `solicitar aprovacao           ` iv_op = 'REQUEST' iv_reason = `ativacao da raiz` ).
    go( iv_t = `aprovar a propria             ` iv_op = 'APPROVE' ).
    other_user( ).
    go( iv_t = `aprovar sem nivel 1           ` iv_op = 'APPROVE' iv_reason = `ok` ).
    go( iv_t = `aprovar nivel 1 (gestor fiscal)` iv_op = 'APPROVEL1' iv_reason = `ok` ).
    go( iv_t = `nivel 2 pela mesma pessoa      ` iv_op = 'APPROVE' iv_reason = `ok` ).
    l1_other( ).
    go( iv_t = `aprovar nivel 2 (Contabilidade)` iv_op = 'APPROVE' iv_reason = `ok` ).

    out->write( |--- Inativar ---| ).
    go( iv_t = `inativar sem motivo           ` iv_op = 'INACTIVATE' ).
    go( iv_t = `inativar com CNPJ em uso      ` iv_op = 'INACTIVATE' iv_reason = `encerramento` ).
    cnpjs_to( iv_status = `I` ).
    go( iv_t = `inativar sem CNPJ em uso      ` iv_op = 'INACTIVATE' iv_reason = `encerramento` ).
    other_user( ).
    go( iv_t = `rejeitar sem comentario       ` iv_op = 'REJECT' ).
    go( iv_t = `rejeitar com comentario       ` iv_op = 'REJECT' iv_reason = `ainda em uso` ).
    go( iv_t = `inativar de novo              ` iv_op = 'INACTIVATE' iv_reason = `encerramento 2` ).
    other_user( ).
    go( iv_t = `aprovar a inativacao          ` iv_op = 'APPROVE' iv_reason = `ok` ).
    go( iv_t = `reativar sem motivo           ` iv_op = 'REACTIVATE' ).
    go( iv_t = `reativar com motivo           ` iv_op = 'REACTIVATE' iv_reason = `retomada` ).

    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'A' AND requested_at >= @lv_since INTO @DATA(lv_ap).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'R' AND requested_at >= @lv_since INTO @DATA(lv_rj).
    out->write( |Solicitacoes da raiz: aprovadas { lv_ap } (esperado 2), rejeitadas { lv_rj } (esperado 1)| ).

    MODIFY ztxo_root FROM TABLE @lt_root0.
    MODIFY ztxo_cnpj FROM TABLE @lt_cnpj0.
    DELETE FROM ztxo_approval WHERE object_uuid = @mv_uuid AND requested_at >= @lv_since.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr1).
    out->write( |Restaurado: raiz { st( ) }; solicitacoes { lv_appr1 } (antes { lv_appr0 })| ).
  ENDMETHOD.

ENDCLASS.

