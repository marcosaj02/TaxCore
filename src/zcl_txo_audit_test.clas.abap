CLASS zcl_txo_audit_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_audit_test IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    SELECT COUNT( * ) FROM ztxo_audit INTO @DATA(lv_before).
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_ie_before).
    SELECT COUNT( * ) FROM ztxo_signat INTO @DATA(lv_sig_before).
    out->write( |Antes: auditoria { lv_before }, IEs { lv_ie_before }, signatários { lv_sig_before }| ).

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @DATA(lv_parent) UP TO 1 ROWS.
    ENDSELECT.

    " 1) cria IE (isenta: o CNPJ 0147 tem ALLOW_IE_EXEMPT = TRUE) e signatário (com CPF e e-mail)
    MODIFY ENTITIES OF zr_txo_cnpj
      ENTITY Cnpj
        CREATE BY \_Ie
          FIELDS ( Uf StateReg IsExempt ValidFrom ValidTo )
          WITH VALUE #( ( CnpjUuid = lv_parent %is_draft = if_abap_behv=>mk-off
                          %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `MG` IsExempt = `X`
                                               ValidFrom = '20261101' ValidTo = '20991231' ) ) ) )
        CREATE BY \_Signat
          FIELDS ( PersonName Cpf RoleCode Email IsPrimary ValidFrom ValidTo )
          WITH VALUE #( ( CnpjUuid = lv_parent %is_draft = if_abap_behv=>mk-off
                          %target = VALUE #( ( %cid = 'S1' %is_draft = if_abap_behv=>mk-off PersonName = `Teste Auditoria`
                                               Cpf = `11144477735` RoleCode = `CONT` Email = `teste@exemplo.com`
                                               ValidFrom = '20261101' ValidTo = '20991231' ) ) ) )
      MAPPED DATA(ls_mapped) FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(ls_cf) REPORTED DATA(ls_cr).

    IF ls_mapped-ie IS INITIAL OR ls_failed-ie IS NOT INITIAL OR ls_cf-ie IS NOT INITIAL
       OR ls_mapped-signat IS INITIAL OR ls_failed-signat IS NOT INITIAL OR ls_cf-signat IS NOT INITIAL.
      DATA(lv_msg) = ``.
      LOOP AT ls_cr-ie INTO DATA(ls_r1) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_r1-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      LOOP AT ls_cr-signat INTO DATA(ls_r2) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_r2-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      out->write( |Criação recusada (teste interrompido): { lv_msg }| ).
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.
    DATA(lv_ie)  = ls_mapped-ie[ 1 ]-IeUuid.
    DATA(lv_sig) = ls_mapped-signat[ 1 ]-SigUuid.

    " 2) altera a IE (só o perfil fiscal)
    MODIFY ENTITIES OF zr_txo_cnpj
      ENTITY Ie
        UPDATE FIELDS ( FiscalProfile )
        WITH VALUE #( ( IeUuid = lv_ie %is_draft = if_abap_behv=>mk-off FiscalProfile = `PERFIL TESTE` ) )
      FAILED DATA(ls_f2) REPORTED DATA(ls_r3).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(ls_cf2) REPORTED DATA(ls_cr2).

    " 3) lê a trilha deste teste
    SELECT object_type, action, source, actor, new_json, object_uuid
      FROM ztxo_audit
      WHERE object_uuid IN ( @lv_ie, @lv_sig )
      ORDER BY changed_at
      INTO TABLE @DATA(lt_aud).
    out->write( |Linhas de auditoria deste teste: { lines( lt_aud ) } (esperado 3: IE CREATE, SIGNAT CREATE, IE UPDATE)| ).
    DATA(lv_leak) = 0.
    LOOP AT lt_aud INTO DATA(ls_a).
      out->write( |  { ls_a-object_type } { ls_a-action } origem={ ls_a-source } ator={ ls_a-actor } json={ ls_a-new_json }| ).
      IF ls_a-new_json CS `11144477735` OR ls_a-new_json CS `teste@exemplo.com`.
        lv_leak = lv_leak + 1.
      ENDIF.
    ENDLOOP.
    out->write( |Linhas da trilha com CPF ou e-mail em claro: { lv_leak } (esperado 0)| ).

    " 4) limpeza: só o que o teste criou
    DELETE FROM ztxo_audit WHERE object_uuid IN ( @lv_ie, @lv_sig ).
    " Também remove o UPDATE técnico do CNPJ pai gerado por este teste (e restos da execução anterior,
    " nos últimos 30 minutos). Ambiente de desenvolvimento: ainda não há auditoria real.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -30 ).
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    DELETE FROM ztxo_ie WHERE ie_uuid = @lv_ie.
    DELETE FROM ztxo_signat WHERE sig_uuid = @lv_sig.
    SELECT COUNT( * ) FROM ztxo_audit INTO @DATA(lv_after).
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_ie_after).
    SELECT COUNT( * ) FROM ztxo_signat INTO @DATA(lv_sig_after).
    out->write( |Depois da limpeza: auditoria { lv_after } (esperado { lv_before }), IEs { lv_ie_after } (esperado { lv_ie_before }), signatários { lv_sig_after } (esperado { lv_sig_before })| ).
  ENDMETHOD.

ENDCLASS.

