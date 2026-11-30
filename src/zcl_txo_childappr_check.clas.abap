CLASS zcl_txo_childappr_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_ie  TYPE sysuuid_x16.

    METHODS other_user.
    METHODS st
      RETURNING VALUE(rv) TYPE string.
    METHODS go
      IMPORTING iv_t TYPE string iv_op TYPE string iv_reason TYPE string OPTIONAL.
ENDCLASS.


CLASS zcl_txo_childappr_check IMPLEMENTATION.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_type = 'IE' AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD st.
    SELECT SINGLE status FROM ztxo_ie WHERE ie_uuid = @mv_ie INTO @DATA(lv_s).
    rv = lv_s.
  ENDMETHOD.

  METHOD go.
    DATA(ls_p) = VALUE za_txo_reason( Reason = iv_reason ).
    CASE iv_op.
      WHEN 'REQUEST'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Ie
          EXECUTE requestApproval FROM VALUE #( ( IeUuid = mv_ie %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Ie
          EXECUTE approve FROM VALUE #( ( IeUuid = mv_ie %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Ie
          EXECUTE reject FROM VALUE #( ( IeUuid = mv_ie %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED f REPORTED r.
    ENDCASE.
    DATA(lv_msg) = ``.
    LOOP AT r-ie INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-ie IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `acao desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-ie IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: status ` && st( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).

    SELECT COUNT( * ) FROM ztxo_cnpj_d WHERE cnpj = '44838979000228' INTO @DATA(lv_d).
    IF lv_d > 0.
      out->write( |Ha rascunho de CNPJ aberto ({ lv_d }): descarte e rode de novo.| ).
      RETURN.
    ENDIF.

    SELECT SINGLE cnpj_uuid, status FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @DATA(ls_c).

    " ---- ORG-VAL-019: CNPJ 0228 nao tem endereco fiscal ----
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE requestApproval FROM VALUE #( ( CnpjUuid = ls_c-cnpj_uuid %is_draft = if_abap_behv=>mk-off
                                              %param = VALUE za_txo_reason( Reason = `ativacao` ) ) )
      FAILED DATA(f0) REPORTED DATA(r0).
    DATA(lv_m0) = ``.
    LOOP AT r0-cnpj INTO DATA(ls_r0) WHERE %msg IS BOUND.
      lv_m0 = lv_m0 && ls_r0-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    ROLLBACK ENTITIES.
    out->write( |[ORG-VAL-019 sem endereco FI] recusado = { xsdbool( f0-cnpj IS NOT INITIAL ) }: { lv_m0 }| ).
    out->write( |  pre-ativacao do 0147 (tem FI): [{ zcl_txo_preact=>cnpj( VALUE #( ) ) }] (so confere que nao dumpa)| ).

    " ---- IE de teste no 0228 ----
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = ls_c-cnpj_uuid %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `AM` StateReg = `123456789`
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT SINGLE ie_uuid, status FROM ztxo_ie WHERE cnpj_uuid = @ls_c-cnpj_uuid AND uf = 'AM' INTO @DATA(ls_ie).
    mv_ie = ls_ie-ie_uuid.
    out->write( |IE de teste criada com status { ls_ie-status } (A = nasce ativa sem o parametro)| ).

    " forca N para testar o fluxo de aprovacao
    UPDATE ztxo_ie SET status = 'N' WHERE ie_uuid = @mv_ie.
    COMMIT WORK.

    go( iv_t = `aprovar sem solicitar   ` iv_op = 'APPROVE' ).
    go( iv_t = `solicitar aprovacao     ` iv_op = 'REQUEST' iv_reason = `ativar IE` ).
    go( iv_t = `aprovar a propria       ` iv_op = 'APPROVE' ).
    other_user( ).
    go( iv_t = `rejeitar sem comentario ` iv_op = 'REJECT' ).
    go( iv_t = `rejeitar com comentario ` iv_op = 'REJECT' iv_reason = `nao procede` ).
    go( iv_t = `solicitar de novo       ` iv_op = 'REQUEST' iv_reason = `ativar IE` ).
    other_user( ).
    go( iv_t = `aprovar (outro usuario) ` iv_op = 'APPROVE' iv_reason = `ok` ).

    SELECT status, COUNT( * ) AS n FROM ztxo_approval WHERE object_type = 'IE' GROUP BY status INTO TABLE @DATA(lt_ap).
    LOOP AT lt_ap INTO DATA(ls_ap).
      out->write( |  solicitacoes IE situacao { ls_ap-status }: { ls_ap-n }| ).
    ENDLOOP.

    " ---- parametro: so entidades com aprovacao honram REQUIRE_APPROVAL_ON_ACTIVATE ----
    out->write( |COMP pode nascer N? { zcl_txo_status=>requires_approval( `COMP` ) } (esperado vazio: nao tem aprovacao)| ).

    " ---- limpeza ----
    DELETE FROM ztxo_ie WHERE ie_uuid = @mv_ie.
    DELETE FROM ztxo_approval WHERE object_type = 'IE'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @ls_c-cnpj_uuid INTO @DATA(lv_fin).
    out->write( |CNPJ 0228 status final { lv_fin } (antes { ls_c-status })| ).
  ENDMETHOD.

ENDCLASS.

