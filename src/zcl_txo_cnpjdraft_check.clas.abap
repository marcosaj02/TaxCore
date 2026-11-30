CLASS zcl_txo_cnpjdraft_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_cnpjdraft_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -3 ).
    SELECT SINGLE cnpj_uuid, trade_name FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @DATA(ls_c).
    DATA(lv_u) = ls_c-cnpj_uuid.
    out->write( |CNPJ 0228: nome fantasia antes = { ls_c-trade_name }| ).

    " ---------- Cenario 1: editar, criar IE no rascunho, preparar, ativar ----------
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Edit FROM VALUE #( ( %cid = `E1` %key-CnpjUuid = lv_u %param-preserve_changes = abap_false ) )
      FAILED DATA(fe) REPORTED DATA(re).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_cnpj_d WHERE cnpj = '44838979000228' INTO @DATA(n_d).
    out->write( |1. editar: rascunho do 0228 aberto { n_d } (esperado 1)| ).

    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      UPDATE FIELDS ( TradeName )
      WITH VALUE #( ( CnpjUuid = lv_u %is_draft = if_abap_behv=>mk-on TradeName = `Alterado no rascunho` ) )
      FAILED DATA(fu) REPORTED DATA(ru).
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = lv_u %is_draft = if_abap_behv=>mk-on
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-on Uf = `PR` StateReg = `1234567890`
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(mi) FAILED DATA(fi) REPORTED DATA(ri).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_ie_d WHERE uf = 'PR' INTO @DATA(n_ied).
    SELECT COUNT( * ) FROM ztxo_ie   WHERE uf = 'PR' AND cnpj_uuid = @lv_u INTO @DATA(n_iea).
    out->write( |2. IE no rascunho: rascunho { n_ied }, ativo { n_iea } (esperado 1 e 0)| ).

    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Prepare FROM VALUE #( ( %key-CnpjUuid = lv_u ) )
      FAILED DATA(fp) REPORTED DATA(rp).
    COMMIT ENTITIES.
    out->write( |3. preparar: falhas { lines( fp-cnpj ) } (esperado 0)| ).

    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Activate FROM VALUE #( ( %cid = `A1` %key-CnpjUuid = lv_u ) )
      MAPPED DATA(ma) FAILED DATA(fa) REPORTED DATA(ra).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cfa) REPORTED DATA(cra).
    DATA(lv_msg) = ``.
    LOOP AT cra-cnpj INTO DATA(ls_c1) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c1-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    LOOP AT cra-ie INTO DATA(ls_i1) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_i1-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    SELECT SINGLE trade_name FROM ztxo_cnpj WHERE cnpj_uuid = @lv_u INTO @DATA(lv_tn).
    SELECT SINGLE status FROM ztxo_ie WHERE uf = 'PR' AND cnpj_uuid = @lv_u INTO @DATA(lv_ie_st).
    SELECT COUNT( * ) FROM ztxo_cnpj_d WHERE cnpj = '44838979000228' INTO @n_d.
    out->write( |4. ativar: falhas { lines( fa-cnpj ) + lines( cfa-cnpj ) + lines( cfa-ie ) }; nome fantasia agora { lv_tn }; IE PR status { lv_ie_st }; rascunhos { n_d } (esperado 0)| ).
    IF lv_msg IS NOT INITIAL.
      out->write( |   mensagens: { lv_msg }| ).
    ENDIF.

    " ---------- Cenario 2: IE invalida no rascunho nao pode ativar ----------
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Edit FROM VALUE #( ( %cid = `E2` %key-CnpjUuid = lv_u %param-preserve_changes = abap_false ) )
      FAILED DATA(fe2) REPORTED DATA(re2).
    COMMIT ENTITIES.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = lv_u %is_draft = if_abap_behv=>mk-on
                      %target = VALUE #( ( %cid = 'I2' %is_draft = if_abap_behv=>mk-on Uf = `ZZ` StateReg = `999999999`
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(mi2) FAILED DATA(fi2) REPORTED DATA(ri2).
    COMMIT ENTITIES.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Prepare FROM VALUE #( ( %key-CnpjUuid = lv_u ) )
      FAILED DATA(fp2) REPORTED DATA(rp2).
    DATA(lv_m2) = ``.
    LOOP AT rp2-ie INTO DATA(ls_rp) WHERE %msg IS BOUND.
      lv_m2 = lv_m2 && ls_rp-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    out->write( |5. preparar com IE de UF invalida (ZZ): mensagens: { lv_m2 }| ).
    COMMIT ENTITIES.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Activate FROM VALUE #( ( %cid = `A2` %key-CnpjUuid = lv_u ) )
      MAPPED DATA(ma2) FAILED DATA(fa2) REPORTED DATA(ra2).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cfa2) REPORTED DATA(cra2).
    SELECT COUNT( * ) FROM ztxo_ie WHERE uf = 'ZZ' INTO @DATA(n_zz).
    out->write( |6. ativar com IE invalida: IE ZZ gravada no ativo? { n_zz } (esperado 0); falhas { lines( fa2-cnpj ) + lines( cfa2-cnpj ) + lines( cfa2-ie ) }| ).

    " Descartar o que sobrou
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Discard FROM VALUE #( ( %key-CnpjUuid = lv_u ) )
      FAILED DATA(fd) REPORTED DATA(rd).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_cnpj_d WHERE cnpj = '44838979000228' INTO @n_d.
    out->write( |7. descartar: rascunhos do 0228 { n_d } (esperado 0)| ).

    " Limpeza: restaura o 0228
    DELETE FROM ztxo_ie_d WHERE uf = 'PR' OR uf = 'ZZ'.
    DELETE FROM ztxo_ie WHERE cnpj_uuid = @lv_u AND ( uf = 'PR' OR uf = 'ZZ' ).
    UPDATE ztxo_cnpj SET trade_name = @ls_c-trade_name WHERE cnpj_uuid = @lv_u.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    COMMIT WORK.
    SELECT SINGLE trade_name FROM ztxo_cnpj WHERE cnpj_uuid = @lv_u INTO @DATA(lv_back).
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(n_ie_all).
    out->write( |Restaurado: nome fantasia { lv_back }; IEs no total { n_ie_all } (esperado 4)| ).
  ENDMETHOD.

ENDCLASS.

