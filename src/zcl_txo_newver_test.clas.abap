CLASS zcl_txo_newver_test DEFINITION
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
    METHODS kids
      RETURNING VALUE(rv_text) TYPE string.
    METHODS newver
      IMPORTING iv_t TYPE string iv_from TYPE d iv_reason TYPE string.
    METHODS approve
      IMPORTING iv_t TYPE string.
    METHODS other_user.
    METHODS reset_a.
ENDCLASS.


CLASS zcl_txo_newver_test IMPLEMENTATION.

  METHOD state.
    SELECT SINGLE status, valid_from, valid_to FROM ztxo_cnpj WHERE cnpj_uuid = @mv_uuid INTO @DATA(ls_c).
    rv_text = |status { ls_c-status } vigência { ls_c-valid_from } a { ls_c-valid_to }|.
  ENDMETHOD.

  METHOD kids.
    SELECT MAX( valid_to ) FROM ztxo_ie     WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_ie).
    SELECT MAX( valid_to ) FROM ztxo_im     WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_im).
    SELECT MAX( valid_to ) FROM ztxo_addr   WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_ad).
    SELECT MAX( valid_to ) FROM ztxo_signat WHERE cnpj_uuid = @mv_uuid INTO @DATA(lv_sg).
    rv_text = |maior fim dos filhos: IE { lv_ie } IM { lv_im } endereço { lv_ad } signatário { lv_sg }|.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_uuid AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD reset_a.
    UPDATE ztxo_cnpj SET status = 'A' WHERE cnpj_uuid = @mv_uuid.
    COMMIT WORK.
  ENDMETHOD.

  METHOD newver.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE newVersion FROM VALUE #( ( CnpjUuid = mv_uuid %is_draft = if_abap_behv=>mk-off
                                         %param = VALUE #( NewFrom = iv_from Reason = iv_reason ) ) )
      FAILED DATA(f) REPORTED DATA(r).
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO (banco: { state( ) }): { COND string( WHEN lv_msg IS INITIAL THEN `ação desabilitada pelo status` ELSE lv_msg ) }| ).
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
      mo_out->write( |[{ iv_t }] RECUSADO (banco: { state( ) }): { COND string( WHEN lv_msg IS INITIAL THEN `ação desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-cnpj IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: ` && state( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @mv_uuid UP TO 1 ROWS.
    ENDSELECT.
    SELECT * FROM ztxo_cnpj    WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_cnpj0).
    SELECT * FROM ztxo_ie      WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_ie0).
    SELECT * FROM ztxo_im      WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_im0).
    SELECT * FROM ztxo_addr    WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_addr0).
    SELECT * FROM ztxo_signat  WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_sig0).
    SELECT * FROM ztxo_orgmap  WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_map0).
    SELECT * FROM ztxo_acclink WHERE cnpj_uuid = @mv_uuid INTO TABLE @DATA(lt_acc0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_appr0).

    out->write( |Antes: { state( ) }; { kids( ) }| ).
    UPDATE ztxo_cnpj SET status = 'N' WHERE cnpj_uuid = @mv_uuid.
    newver( iv_t = `CNPJ em status Novo         ` iv_from = '20270101' iv_reason = `teste` ).
    reset_a( ).

    newver( iv_t = `sem motivo                  ` iv_from = '20270101' iv_reason = `` ).
    reset_a( ).
    newver( iv_t = `sem data                    ` iv_from = '00000000' iv_reason = `teste` ).
    reset_a( ).
    newver( iv_t = `início antes da vigência    ` iv_from = '20260101' iv_reason = `teste` ).
    reset_a( ).
    newver( iv_t = `válida (início 2027-01-01)  ` iv_from = '20270101' iv_reason = `mudança de regime` ).
    approve( iv_t = `aprovar a própria          ` ).
    other_user( ).
    approve( iv_t = `aprovar (solicitante outro)` ).
    out->write( |      { kids( ) }| ).
    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @mv_uuid AND change_type = 'RETRO_VALIDITY' AND status = 'A' INTO @DATA(lv_ok).
    out->write( |      solicitações RETRO_VALIDITY aprovadas: { lv_ok }| ).

    " Restaura exatamente o que existia antes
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
    out->write( |Restaurado: { state( ) }; { kids( ) }; solicitações { lv_appr1 } (antes { lv_appr0 })| ).
  ENDMETHOD.

ENDCLASS.

