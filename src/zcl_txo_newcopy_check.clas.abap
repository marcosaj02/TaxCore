CLASS zcl_txo_newcopy_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_old TYPE sysuuid_x16.

    METHODS new_uuid
      RETURNING VALUE(rv_uuid) TYPE sysuuid_x16.
    METHODS show
      IMPORTING iv_title TYPE string.
    METHODS reset_old.
    METHODS other_user.
    METHODS go
      IMPORTING iv_t TYPE string iv_op TYPE string iv_uuid TYPE sysuuid_x16
                iv_reason TYPE string OPTIONAL iv_from TYPE d OPTIONAL.
ENDCLASS.


CLASS zcl_txo_newcopy_check IMPLEMENTATION.

  METHOD new_uuid.
    SELECT cnpj_uuid FROM ztxo_cnpj
      WHERE cnpj = '44838979000147' AND cnpj_uuid <> @mv_old
      ORDER BY created_at DESCENDING INTO @rv_uuid UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD reset_old.
    UPDATE ztxo_cnpj SET status = 'A' WHERE cnpj_uuid = @mv_old.
    COMMIT WORK.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE change_type = 'RETRO_VALIDITY' AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD show.
    mo_out->write( |  { iv_title }| ).
    SELECT cnpj_uuid, status, valid_from, valid_to, cnpj_order FROM ztxo_cnpj
      WHERE cnpj = '44838979000147' ORDER BY created_at ASCENDING INTO TABLE @DATA(lt_c).
    LOOP AT lt_c INTO DATA(ls_c).
      DATA(lv_tag) = COND string( WHEN ls_c-cnpj_uuid = mv_old THEN `ATUAL ` ELSE `COPIA ` ).
      DATA(lv_u) = ls_c-cnpj_uuid.
      SELECT COUNT( * ) FROM ztxo_ie     WHERE cnpj_uuid = @lv_u AND status = @ls_c-status INTO @DATA(n_ie).
      SELECT COUNT( * ) FROM ztxo_im     WHERE cnpj_uuid = @lv_u AND status = @ls_c-status INTO @DATA(n_im).
      SELECT COUNT( * ) FROM ztxo_addr   WHERE cnpj_uuid = @lv_u AND status = @ls_c-status INTO @DATA(n_ad).
      SELECT COUNT( * ) FROM ztxo_signat WHERE cnpj_uuid = @lv_u AND status = @ls_c-status INTO @DATA(n_sg).
      SELECT MAX( valid_from ) FROM ztxo_ie WHERE cnpj_uuid = @lv_u INTO @DATA(lv_ief).
      SELECT MAX( valid_to )   FROM ztxo_ie WHERE cnpj_uuid = @lv_u INTO @DATA(lv_iet).
      mo_out->write( |    { lv_tag } status { ls_c-status } vigencia { ls_c-valid_from } a { ls_c-valid_to } ordem { ls_c-cnpj_order }; filhos no mesmo status: IE { n_ie } IM { n_im } END { n_ad } SIG { n_sg }; IE de { lv_ief } ate { lv_iet }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD go.
    DATA(ls_reason) = VALUE za_txo_reason( Reason = iv_reason ).
    DATA(ls_nv)     = VALUE za_txo_newversion( NewFrom = iv_from Reason = iv_reason ).
    CASE iv_op.
      WHEN 'NEWVERSION'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE newVersion FROM VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_nv ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE approve FROM VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_reason ) )
          FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE reject FROM VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off %param = ls_reason ) )
          FAILED f REPORTED r.
    ENDCASE.
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `acao desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      IF cf-cnpj IS NOT INITIAL.
        DATA(lv_cm) = ``.
        LOOP AT cr-cnpj INTO DATA(ls_cr) WHERE %msg IS BOUND.
          lv_cm = lv_cm && ls_cr-%msg->if_message~get_text( ) && | |.
        ENDLOOP.
        ROLLBACK ENTITIES.
        mo_out->write( |[{ iv_t }] FALHOU NO COMMIT: { lv_cm }| ).
      ELSE.
        mo_out->write( |[{ iv_t }] OK| ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @mv_old UP TO 1 ROWS.
    ENDSELECT.
    SELECT * FROM ztxo_cnpj    WHERE cnpj_uuid = @mv_old INTO TABLE @DATA(lt_cnpj0).
    SELECT * FROM ztxo_ie      WHERE cnpj_uuid = @mv_old INTO TABLE @DATA(lt_ie0).
    SELECT * FROM ztxo_im      WHERE cnpj_uuid = @mv_old INTO TABLE @DATA(lt_im0).
    SELECT * FROM ztxo_addr    WHERE cnpj_uuid = @mv_old INTO TABLE @DATA(lt_ad0).
    SELECT * FROM ztxo_signat  WHERE cnpj_uuid = @mv_old INTO TABLE @DATA(lt_sg0).
    SELECT * FROM ztxo_root INTO TABLE @DATA(lt_root0).
    SELECT COUNT( * ) FROM ztxo_cnpj INTO @DATA(lv_cn0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap0).

    reset_old( ).
    UPDATE ztxo_root SET valid_to = '20991231'.
    COMMIT WORK.
    show( `Antes` ).

    out->write( |--- Recusas ---| ).
    go( iv_t = `sem motivo               ` iv_op = 'NEWVERSION' iv_uuid = mv_old iv_from = '20270101' ).
    reset_old( ).
    go( iv_t = `inicio antes da vigencia ` iv_op = 'NEWVERSION' iv_uuid = mv_old iv_from = '20260101' iv_reason = `teste` ).
    reset_old( ).

    out->write( |--- Cenario 1: solicitar e REJEITAR ---| ).
    go( iv_t = `solicitar nova versao    ` iv_op = 'NEWVERSION' iv_uuid = mv_old iv_from = '20270101' iv_reason = `mudanca de regime` ).
    show( `Depois de solicitar` ).
    DATA(lv_new1) = new_uuid( ).
    go( iv_t = `segunda solicitacao      ` iv_op = 'NEWVERSION' iv_uuid = mv_old iv_from = '20270201' iv_reason = `outra` ).
    reset_old( ).
    other_user( ).
    go( iv_t = `rejeitar a copia         ` iv_op = 'REJECT' iv_uuid = lv_new1 iv_reason = `nao procede` ).
    show( `Depois de rejeitar` ).

    out->write( |--- Cenario 2: solicitar e APROVAR ---| ).
    reset_old( ).
    go( iv_t = `solicitar nova versao    ` iv_op = 'NEWVERSION' iv_uuid = mv_old iv_from = '20270101' iv_reason = `mudanca de regime` ).
    DATA(lv_new2) = new_uuid( ).
    go( iv_t = `aprovar a propria        ` iv_op = 'APPROVE' iv_uuid = lv_new2 ).
    other_user( ).
    go( iv_t = `aprovar (outro usuario)  ` iv_op = 'APPROVE' iv_uuid = lv_new2 iv_reason = `ok` ).
    show( `Depois de aprovar` ).
    SELECT MAX( valid_to ) FROM ztxo_signat WHERE cnpj_uuid = @mv_old INTO @DATA(lv_sg_old).
    SELECT MAX( valid_to ) FROM ztxo_im     WHERE cnpj_uuid = @mv_old INTO @DATA(lv_im_old).
    out->write( |  filhos da versao ATUAL (encerrada): fim do signatario { lv_sg_old }, fim da IM { lv_im_old } (esperado 20261231)| ).

    " Restaura: apaga as copias (CNPJ e filhos) e devolve o estado anterior
    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147' AND cnpj_uuid <> @mv_old INTO TABLE @DATA(lt_copies).
    LOOP AT lt_copies INTO DATA(ls_cp).
      DELETE FROM ztxo_ie      WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_im      WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_addr    WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_signat  WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_orgmap  WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_acclink WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
      DELETE FROM ztxo_cnpj    WHERE cnpj_uuid = @ls_cp-cnpj_uuid.
    ENDLOOP.
    MODIFY ztxo_root   FROM TABLE @lt_root0.
    MODIFY ztxo_cnpj   FROM TABLE @lt_cnpj0.
    MODIFY ztxo_ie     FROM TABLE @lt_ie0.
    MODIFY ztxo_im     FROM TABLE @lt_im0.
    MODIFY ztxo_addr   FROM TABLE @lt_ad0.
    MODIFY ztxo_signat FROM TABLE @lt_sg0.
    DELETE FROM ztxo_approval WHERE change_type = 'RETRO_VALIDITY'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_cnpj INTO @DATA(lv_cn1).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_ap1).
    out->write( |Restaurado: CNPJs { lv_cn1 } (antes { lv_cn0 }), solicitacoes { lv_ap1 } (antes { lv_ap0 })| ).
    show( `Depois da restauracao` ).
  ENDMETHOD.

ENDCLASS.

