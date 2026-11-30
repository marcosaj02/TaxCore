CLASS zcl_txo_approval_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out  TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_uuid TYPE sysuuid_x16.

    METHODS act
      IMPORTING iv_t      TYPE string
                iv_action TYPE string
                iv_reason TYPE string OPTIONAL.
    METHODS status
      RETURNING VALUE(rv_status) TYPE string.
    METHODS other_user.
    METHODS counts.
ENDCLASS.


CLASS zcl_txo_approval_test IMPLEMENTATION.

  METHOD status.
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_s).
    rv_status = lv_s.
  ENDMETHOD.

  METHOD other_user.
    " Só há um usuário de desenvolvimento: simula que a solicitação pendente veio de outra pessoa.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_uuid AND status = 'P'.
  ENDMETHOD.

  METHOD counts.
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'P' INTO @DATA(lv_p).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'A' INTO @DATA(lv_a).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND status = 'R' INTO @DATA(lv_r).
    mo_out->write( |      solicitações: pendentes { lv_p }, aprovadas { lv_a }, rejeitadas { lv_r }| ).
  ENDMETHOD.

  METHOD act.
    DATA(lv_before) = status( ).

    DATA(ls_param)  = VALUE za_txo_reason( Reason = iv_reason ).

    CASE iv_action.
      WHEN 'REQUEST'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE requestApproval FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE approve FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE reject FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'INACTIVATE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE inactivate FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
      WHEN 'REACTIVATE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE reactivate FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_param ) )
          FAILED f REPORTED r.
    ENDCASE.

    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.

    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO ({ lv_before } fica { status( ) }): { COND string( WHEN lv_msg IS INITIAL THEN `ação desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      IF cf-cnpj IS NOT INITIAL.
        ROLLBACK ENTITIES.
        mo_out->write( |[{ iv_t }] FALHOU NO COMMIT| ).
      ELSE.
        mo_out->write( |[{ iv_t }] OK: status { lv_before } -> { status( ) }| ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @mv_uuid UP TO 1 ROWS.
    ENDSELECT.

    " Foto do estado atual do CNPJ e dos filhos, para restaurar no fim
    SELECT * FROM ztxo_cnpj    WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_cnpj0).
    SELECT * FROM ztxo_ie      WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_ie0).
    SELECT * FROM ztxo_im      WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_im0).
    SELECT * FROM ztxo_addr    WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_addr0).
    SELECT * FROM ztxo_signat  WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_sig0).
    SELECT * FROM ztxo_orgmap  WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_map0).
    SELECT * FROM ztxo_acclink WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_acc0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr0).
    out->write( |Estado inicial do CNPJ 0147: status { status( ) }; filhos: IE { lines( lt_ie0 ) }, IM { lines( lt_im0 ) }, endereço { lines( lt_addr0 ) }, signatário { lines( lt_sig0 ) }, ORGMAP { lines( lt_map0 ) }, ACCLINK { lines( lt_acc0 ) }| ).

    " Parte de um status conhecido (Novo)
    UPDATE ztxo_cnpj SET status = 'N' WHERE cnpj_uuid = @mv_uuid.

    out->write( |--- Solicitar e decidir ---| ).
    act( iv_t = `aprovar sem solicitação          ` iv_action = 'APPROVE' ).
    act( iv_t = `solicitar aprovação              ` iv_action = 'REQUEST' iv_reason = `teste de fluxo` ).
    counts( ).
    act( iv_t = `aprovar a própria solicitação    ` iv_action = 'APPROVE' ).
    other_user( ).
    act( iv_t = `rejeitar sem comentário          ` iv_action = 'REJECT' ).
    act( iv_t = `rejeitar com comentário          ` iv_action = 'REJECT' iv_reason = `dados incompletos` ).
    counts( ).
    act( iv_t = `solicitar de novo                ` iv_action = 'REQUEST' iv_reason = `segunda tentativa` ).
    other_user( ).
    act( iv_t = `aprovar (solicitante outro)      ` iv_action = 'APPROVE' iv_reason = `ok` ).
    counts( ).

    out->write( |--- Inativar (exige aprovação e encerra filhos) ---| ).
    act( iv_t = `inativar sem motivo              ` iv_action = 'INACTIVATE' ).
    act( iv_t = `inativar com motivo              ` iv_action = 'INACTIVATE' iv_reason = `encerramento de teste` ).
    other_user( ).
    act( iv_t = `rejeitar a inativação            ` iv_action = 'REJECT' iv_reason = `ainda em uso` ).
    act( iv_t = `inativar de novo                 ` iv_action = 'INACTIVATE' iv_reason = `encerramento de teste 2` ).
    other_user( ).
    act( iv_t = `aprovar a inativação             ` iv_action = 'APPROVE' iv_reason = `ok` ).
    SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @mv_uuid AND status = 'I' INTO @DATA(lv_ie_i).
    SELECT COUNT( * ) FROM ztxo_signat WHERE cnpj_uuid = @mv_uuid AND status = 'I' INTO @DATA(lv_sig_i).
    SELECT COUNT( * ) FROM ztxo_orgmap WHERE cnpj_uuid = @mv_uuid AND status = 'I' INTO @DATA(lv_map_i).
    SELECT COUNT( * ) FROM ztxo_acclink WHERE cnpj_uuid = @mv_uuid AND status = 'I' INTO @DATA(lv_acc_i).
    out->write( |      filhos encerrados: IE { lv_ie_i } de { lines( lt_ie0 ) }, signatário { lv_sig_i } de { lines( lt_sig0 ) }, ORGMAP { lv_map_i } de { lines( lt_map0 ) }, ACCLINK { lv_acc_i } de { lines( lt_acc0 ) }| ).
    counts( ).

    out->write( |--- Reativar ---| ).
    act( iv_t = `reativar sem motivo              ` iv_action = 'REACTIVATE' ).
    act( iv_t = `reativar com motivo              ` iv_action = 'REACTIVATE' iv_reason = `retomada` ).

    out->write( |--- Autorização e trilha ---| ).
    SELECT object_type, action FROM ztxo_audit WHERE changed_at >= @lv_since INTO TABLE @DATA(lt_aud).
    DATA(lv_cnpj_upd) = REDUCE i( INIT n = 0 FOR a IN lt_aud WHERE ( object_type = 'CNPJ' AND action = 'UPDATE' ) NEXT n = n + 1 ).
    out->write( |      linhas da trilha de auditoria para CNPJ UPDATE: { lv_cnpj_upd }| ).

    " Restaura exatamente o que existia antes do teste
    MODIFY ztxo_cnpj    FROM TABLE @lt_cnpj0.
    MODIFY ztxo_ie      FROM TABLE @lt_ie0.
    MODIFY ztxo_im      FROM TABLE @lt_im0.
    MODIFY ztxo_addr    FROM TABLE @lt_addr0.
    MODIFY ztxo_signat  FROM TABLE @lt_sig0.
    MODIFY ztxo_orgmap  FROM TABLE @lt_map0.
    MODIFY ztxo_acclink FROM TABLE @lt_acc0.
    DELETE FROM ztxo_approval WHERE object_uuid = @mv_uuid AND requested_at >= @lv_since.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr1).
    SELECT COUNT( * ) FROM ztxo_audit INTO @DATA(lv_aud1).
    out->write( |Restaurado: status { status( ) }, solicitações { lv_appr1 } (antes { lv_appr0 }), auditoria { lv_aud1 }| ).
  ENDMETHOD.

ENDCLASS.

