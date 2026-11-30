CLASS zcl_txo_childdel_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_childdel_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).

    SELECT SINGLE cnpj_uuid, status FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @DATA(ls_c).
    DATA(lv_orig) = ls_c-status.
    out->write( |CNPJ 0228 status inicial: { lv_orig }| ).

    " Regras diretas por status do CNPJ pai
    DATA(lt_st) = VALUE string_table( ( `N` ) ( `A` ) ( `V` ) ( `I` ) ( `S` ) ).
    LOOP AT lt_st INTO DATA(lv_st).
      UPDATE ztxo_cnpj SET status = @lv_st WHERE cnpj_uuid = @ls_c-cnpj_uuid.
      COMMIT WORK.
      out->write( |  pai { lv_st }: [{ zcl_txo_del_guard=>child_reason( ls_c-cnpj_uuid ) }]| ).
    ENDLOOP.
    UPDATE ztxo_cnpj SET status = @lv_orig WHERE cnpj_uuid = @ls_c-cnpj_uuid.
    COMMIT WORK.

    " Cria uma IE de teste no 0228 e tenta excluir com o pai pendente e depois com o pai em N
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = ls_c-cnpj_uuid %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `AM` StateReg = `123456789`
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    SELECT SINGLE ie_uuid FROM ztxo_ie WHERE cnpj_uuid = @ls_c-cnpj_uuid AND uf = 'AM' INTO @DATA(lv_ie).
    out->write( |IE de teste criada: { xsdbool( sy-subrc = 0 ) }| ).

    UPDATE ztxo_cnpj SET status = 'V' WHERE cnpj_uuid = @ls_c-cnpj_uuid.
    COMMIT WORK.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Ie
      DELETE FROM VALUE #( ( IeUuid = lv_ie %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(f1) REPORTED DATA(r1).
    ROLLBACK ENTITIES.
    out->write( |Excluir IE com CNPJ pendente: recusado = { xsdbool( f1-ie IS NOT INITIAL ) } (esperado X)| ).

    UPDATE ztxo_cnpj SET status = @lv_orig WHERE cnpj_uuid = @ls_c-cnpj_uuid.
    COMMIT WORK.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Ie
      DELETE FROM VALUE #( ( IeUuid = lv_ie %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(f2) REPORTED DATA(r2).
    IF f2-ie IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @ls_c-cnpj_uuid AND uf = 'AM' INTO @DATA(n_ie).
    out->write( |Excluir IE com CNPJ em { lv_orig }: excluida = { xsdbool( n_ie = 0 AND f2-ie IS INITIAL ) } (esperado X)| ).

    " Listas tecnicas
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'PARAM_CODE' INTO @DATA(lv_l1).
    out->write( |Item de PARAM_CODE: [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_l1 ) }]| ).
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'LEDGER' INTO @DATA(lv_l2).
    out->write( |Item de LEDGER: [{ zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = lv_l2 ) }] (vazio = pode)| ).

    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @ls_c-cnpj_uuid INTO @DATA(lv_fin).
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    out->write( |CNPJ 0228 status final: { lv_fin } (esperado { lv_orig })| ).
  ENDMETHOD.

ENDCLASS.

