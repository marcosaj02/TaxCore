CLASS zcl_txo_fiscalrules_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_c TYPE sysuuid_x16.

    METHODS fc
      IMPORTING iv TYPE abp_behv_op_perm
      RETURNING VALUE(rv) TYPE string.
    METHODS add_addr.
    METHODS add_sig
      IMPORTING iv_cpf TYPE string iv_role TYPE string iv_name TYPE string.
    METHODS add_ie
      IMPORTING iv_reg TYPE string iv_exempt TYPE string iv_t TYPE string.
    METHODS decide
      IMPORTING iv_op TYPE string iv_reason TYPE string OPTIONAL iv_t TYPE string.
    METHODS other_user.
    METHODS l1_other.
    METHODS cnpj_status
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.


CLASS zcl_txo_fiscalrules_check IMPLEMENTATION.

  METHOD fc.
    rv = COND #( WHEN iv = if_abap_behv=>fc-o-enabled THEN `habilitado` ELSE `DESABILITADO` ).
  ENDMETHOD.

  METHOD cnpj_status.
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @mv_c INTO @DATA(lv_s).
    rv = lv_s.
  ENDMETHOD.

  METHOD l1_other.
    " Simula que o nivel 1 foi aprovado por OUTRA pessoa (troca l1_by no payload da solicitacao)
    SELECT appr_uuid, payload_json FROM ztxo_approval
      WHERE object_uuid = @mv_c AND status = 'P' INTO TABLE @DATA(lt_a).
    LOOP AT lt_a INTO DATA(ls_a).
      DATA(lv_new) = replace( val = ls_a-payload_json pcre = `"l1_by":"[^"]*"` with = `"l1_by":"OUTRO2"` occ = 0 ).
      UPDATE ztxo_approval SET payload_json = @lv_new WHERE appr_uuid = @ls_a-appr_uuid.
    ENDLOOP.
    COMMIT WORK.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_uuid = @mv_c AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD add_addr.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Addr FIELDS ( AddrType Country Uf MunicipalityCode City Street HouseNo PostalCode ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'A1' %is_draft = if_abap_behv=>mk-off AddrType = `FI` Country = `BRA` Uf = `SP`
                                           MunicipalityCode = `3550308` City = `Cidade` Street = `Rua Teste` HouseNo = `10`
                                           PostalCode = `01001000` ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
  ENDMETHOD.

  METHOD add_sig.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Signat FIELDS ( PersonName Cpf RoleCode Email IsPrimary ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'S1' %is_draft = if_abap_behv=>mk-off PersonName = iv_name Cpf = iv_cpf
                                           RoleCode = iv_role Email = `teste@exemplo.com` IsPrimary = `X`
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
  ENDMETHOD.

  METHOD add_ie.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg IsExempt ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `AM` StateReg = iv_reg IsExempt = iv_exempt
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-ie INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-ie IS NOT INITIAL OR f-ie IS NOT INITIAL OR cf-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { lv_msg }| ).
    ELSE.
      mo_out->write( |[{ iv_t }] GRAVADO| ).
    ENDIF.
  ENDMETHOD.

  METHOD decide.
    DATA(ls_p) = VALUE za_txo_reason( Reason = iv_reason ).
    CASE iv_op.
      WHEN 'REQUEST'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE requestApproval FROM VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED DATA(f) REPORTED DATA(r).
      WHEN 'APPROVEL1'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE approveL1 FROM VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED f REPORTED r.
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
          EXECUTE approve FROM VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off %param = ls_p ) )
          FAILED f REPORTED r.
    ENDCASE.
    DATA(lv_msg) = ``.
    LOOP AT r-cnpj INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { lv_msg }| ).
    ELSE.
      COMMIT ENTITIES.
      mo_out->write( |[{ iv_t }] OK: status { cnpj_status( ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -3 ).
    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @mv_c.

    " ---- 13: CNPJ pendente (V) nao abre para edicao ----
    UPDATE ztxo_cnpj SET status = 'V' WHERE cnpj_uuid = @mv_c.
    COMMIT WORK.
    GET PERMISSIONS ONLY INSTANCE FEATURES ENTITY zr_txo_cnpj
      FROM VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off ) )
      REQUEST VALUE #( %action-Edit = if_abap_behv=>mk-on )
      RESULT DATA(res_v) FAILED DATA(fres_v) REPORTED DATA(rres_v).
    mo_out->write( |13. Editar com CNPJ em V: { COND string( WHEN lines( res_v-instances ) > 0 THEN fc( res_v-instances[ 1 ]-%action-Edit ) ELSE `habilitado (sem restricao)` ) } (esperado DESABILITADO)| ).
    UPDATE ztxo_cnpj SET status = 'N' WHERE cnpj_uuid = @mv_c.
    COMMIT WORK.
    GET PERMISSIONS ONLY INSTANCE FEATURES ENTITY zr_txo_cnpj
      FROM VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off ) )
      REQUEST VALUE #( %action-Edit = if_abap_behv=>mk-on )
      RESULT DATA(res_n) FAILED DATA(fres_n) REPORTED DATA(rres_n).
    mo_out->write( |   Editar com CNPJ em N: { COND string( WHEN lines( res_n-instances ) > 0 THEN fc( res_n-instances[ 1 ]-%action-Edit ) ELSE `habilitado (sem restricao)` ) } (esperado habilitado)| ).

    " ---- 11: exclusao de filho ----
    mo_out->write( |11. Excluir filho aprovado (A): [{ zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = mv_c iv_status = `A` ) }]| ).
    mo_out->write( |    Excluir filho novo (N): [{ zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = mv_c iv_status = `N` ) }] (vazio = pode)| ).
    mo_out->write( |    Excluir filho em rascunho: [{ zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = mv_c iv_status = `A` iv_draft = abap_true ) }] (vazio = pode)| ).

    " ---- 10: IE isenta nao grava numero ----
    add_ie( iv_reg = `ISENTO` iv_exempt = `X` iv_t = `10. IE isenta com numero ISENTO` ).

    " ---- 1: pre-ativacao exige endereco FI, RESP e representacao legal ----
    mo_out->write( |1. Pre-ativacao sem nada: [{ zcl_txo_preact=>cnpj( mv_c ) }]| ).
    add_addr( ).
    mo_out->write( |   com endereco FI: [{ zcl_txo_preact=>cnpj( mv_c ) }]| ).
    add_sig( iv_cpf = `11144477735` iv_role = `RESP` iv_name = `Responsavel Fiscal Teste` ).
    mo_out->write( |   com RESP: [{ zcl_txo_preact=>cnpj( mv_c ) }]| ).
    add_sig( iv_cpf = `52998224725` iv_role = `SADM` iv_name = `Socio Administrador Teste` ).
    mo_out->write( |   com RESP e SADM: [{ zcl_txo_preact=>cnpj( mv_c ) }] (vazio = pode)| ).

    " ---- 9: aprovar o CNPJ ativa os filhos novos (pacote) ----
    SELECT status, COUNT( * ) AS n FROM ztxo_addr WHERE cnpj_uuid = @mv_c GROUP BY status INTO TABLE @DATA(lt_a0).
    SELECT status, COUNT( * ) AS n FROM ztxo_signat WHERE cnpj_uuid = @mv_c GROUP BY status INTO TABLE @DATA(lt_s0).
    mo_out->write( |9. Antes: enderecos { COND string( WHEN lines( lt_a0 ) > 0 THEN lt_a0[ 1 ]-status ELSE `-` ) }, responsaveis { COND string( WHEN lines( lt_s0 ) > 0 THEN lt_s0[ 1 ]-status ELSE `-` ) } (esperado N)| ).
    decide( iv_op = 'REQUEST' iv_reason = `ativar` iv_t = `solicitar ativacao do CNPJ        ` ).
    other_user( ).
    decide( iv_op = 'APPROVE' iv_reason = `ok` iv_t = `aprovar sem nivel 1                 ` ).
    decide( iv_op = 'APPROVEL1' iv_reason = `ok` iv_t = `aprovar nivel 1 (gestor fiscal)      ` ).
    decide( iv_op = 'APPROVEL1' iv_reason = `ok` iv_t = `nivel 1 repetido                    ` ).
    decide( iv_op = 'APPROVE' iv_reason = `ok` iv_t = `nivel 2 pela mesma pessoa do 1      ` ).
    l1_other( ).
    decide( iv_op = 'APPROVE' iv_reason = `ok` iv_t = `aprovar nivel 2 (Contabilidade)    ` ).
    SELECT COUNT( * ) FROM ztxo_addr   WHERE cnpj_uuid = @mv_c AND status = 'A' INTO @DATA(n_a).
    SELECT COUNT( * ) FROM ztxo_signat WHERE cnpj_uuid = @mv_c AND status = 'A' INTO @DATA(n_s).
    mo_out->write( |   Depois: enderecos ativos { n_a } (esperado 1), responsaveis ativos { n_s } (esperado 2)| ).

    " ---- limpeza: restaura o 0228 ----
    DELETE FROM ztxo_addr   WHERE cnpj_uuid = @mv_c.
    DELETE FROM ztxo_signat WHERE cnpj_uuid = @mv_c.
    DELETE FROM ztxo_ie     WHERE cnpj_uuid = @mv_c AND uf = 'AM'.
    DELETE FROM ztxo_approval WHERE object_uuid = @mv_c AND requested_at >= @lv_since.
    UPDATE ztxo_cnpj SET status = 'N' WHERE cnpj_uuid = @mv_c.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    COMMIT WORK.
    SELECT COUNT( * ) FROM ztxo_signat INTO @DATA(n_sig).
    SELECT COUNT( * ) FROM ztxo_addr INTO @DATA(n_adr).
    mo_out->write( |Restaurado: CNPJ 0228 status { cnpj_status( ) } (antes N); responsaveis { n_sig } (antes 1), enderecos { n_adr } (antes 1)| ).
  ENDMETHOD.

ENDCLASS.

