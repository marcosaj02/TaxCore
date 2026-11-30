CLASS zcl_txo_iedefault_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_c TYPE sysuuid_x16.

    METHODS add_ie
      IMPORTING iv_reg TYPE string
                iv_profile TYPE string
                iv_default TYPE string
                iv_from TYPE d
                iv_to TYPE d
                iv_t TYPE string.
    METHODS clear_am.
ENDCLASS.


CLASS zcl_txo_iedefault_check IMPLEMENTATION.

  METHOD clear_am.
    DELETE FROM ztxo_ie WHERE cnpj_uuid = @mv_c AND uf = 'AM'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD add_ie.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg FiscalProfile IsDefault ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `AM` StateReg = iv_reg
                                           FiscalProfile = iv_profile IsDefault = iv_default
                                           ValidFrom = iv_from ValidTo = iv_to ) ) ) )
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

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -3 ).
    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @mv_c.

    out->write( |--- Uma IE na UF (sem outra): nao exige padrao ---| ).
    add_ie( iv_reg = `111111111` iv_profile = `PROPRIA` iv_default = `` iv_from = '20261101' iv_to = '20261231' iv_t = `IE propria, sem padrao             ` ).
    clear_am( ).

    out->write( |--- Duas finalidades na mesma UF ---| ).
    add_ie( iv_reg = `111111111` iv_profile = `PROPRIA` iv_default = `X` iv_from = '20261101' iv_to = '20261231' iv_t = `IE propria, padrao                ` ).
    add_ie( iv_reg = `222222222` iv_profile = `ST`      iv_default = `X` iv_from = '20261101' iv_to = '20261231' iv_t = `IE ST tambem padrao (2 padroes)    ` ).
    add_ie( iv_reg = `222222222` iv_profile = `ST`      iv_default = ``  iv_from = '20261101' iv_to = '20261231' iv_t = `IE ST, nao padrao (1 padrao so)    ` ).
    add_ie( iv_reg = `333333333` iv_profile = `ST`      iv_default = ``  iv_from = '20261101' iv_to = '20261231' iv_t = `outra ST sobreposta (mesma finalidade)` ).
    clear_am( ).

    out->write( |--- Ambiguidade: duas IEs vigentes na UF sem padrao ---| ).
    add_ie( iv_reg = `111111111` iv_profile = `PROPRIA` iv_default = `` iv_from = '20261101' iv_to = '20261231' iv_t = `primeira IE sem padrao             ` ).
    add_ie( iv_reg = `222222222` iv_profile = `ST`      iv_default = `` iv_from = '20261101' iv_to = '20261231' iv_t = `segunda IE sem nenhum padrao        ` ).
    clear_am( ).

    out->write( |--- Padrao encerrado ---| ).
    add_ie( iv_reg = `111111111` iv_profile = `PROPRIA` iv_default = `X` iv_from = '20260901' iv_to = '20261001' iv_t = `padrao com vigencia ja encerrada    ` ).
    clear_am( ).

    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    COMMIT WORK.
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(n).
    out->write( |Restaurado: IEs no total { n } (esperado 4)| ).
  ENDMETHOD.

ENDCLASS.

