CLASS zcl_txo_rules_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_c228 TYPE sysuuid_x16.

    METHODS say
      IMPORTING iv_t TYPE string iv_ok TYPE abap_boolean iv_msg TYPE string.
    METHODS try_root
      IMPORTING iv_code TYPE string iv_descr TYPE string iv_profile TYPE string.
    METHODS try_cnpj
      IMPORTING iv_cnpj TYPE string iv_t TYPE string.
    METHODS try_addr
      IMPORTING iv_mun TYPE string iv_t TYPE string.
    METHODS try_ie
      IMPORTING iv_reg TYPE string iv_t TYPE string.
ENDCLASS.


CLASS zcl_txo_rules_check IMPLEMENTATION.

  METHOD say.
    mo_out->write( |[{ iv_t }] { COND string( WHEN iv_ok = abap_true THEN `GRAVADO` ELSE `RECUSADO: ` && iv_msg ) }| ).
  ENDMETHOD.

  METHOD try_root.
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      CREATE FIELDS ( RootCnpj GroupName Description ProfileType ValidFrom )
      WITH VALUE #( ( %cid = 'R1' %is_draft = if_abap_behv=>mk-off RootCnpj = iv_code GroupName = `Raiz de regra`
                      Description = iv_descr ProfileType = iv_profile ValidFrom = '20260101' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-root INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-root IS NOT INITIAL OR f-root IS NOT INITIAL.
      ROLLBACK ENTITIES.
      say( iv_t = |Raiz sem { COND string( WHEN iv_descr IS INITIAL THEN `descricao` ELSE `perfil` ) }| iv_ok = abap_false iv_msg = lv_msg ).
    ELSE.
      say( iv_t = |Raiz { iv_code } completa| iv_ok = abap_true iv_msg = `` ).
    ENDIF.
  ENDMETHOD.

  METHOD try_cnpj.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE FIELDS ( Cnpj LegalName TradeName Uf MunicipalityCode CnaeMain LegalNature TaxRegime FiscalEmail ValidFrom ValidTo )
      WITH VALUE #( ( %cid = 'C1' %is_draft = if_abap_behv=>mk-off Cnpj = iv_cnpj LegalName = `Empresa de teste`
                      TradeName = `Teste` Uf = `SP` MunicipalityCode = `3550308` CnaeMain = `7020400`
                      LegalNature = `2062` TaxRegime = `01` FiscalEmail = `teste@exemplo.com`
                      ValidFrom = '20260101' ValidTo = '20261231' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-cnpj INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-cnpj IS NOT INITIAL OR f-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      say( iv_t = iv_t iv_ok = abap_false iv_msg = lv_msg ).
    ELSE.
      say( iv_t = iv_t iv_ok = abap_true iv_msg = `` ).
    ENDIF.
  ENDMETHOD.

  METHOD try_addr.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Addr FIELDS ( AddrType Country Uf MunicipalityCode City Street HouseNo PostalCode ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c228 %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'A1' %is_draft = if_abap_behv=>mk-off AddrType = `FI` Country = `BRA` Uf = `SP`
                                           MunicipalityCode = iv_mun City = `Cidade` Street = `Rua Teste` HouseNo = `10`
                                           PostalCode = `01001000` ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-addr INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-addr IS NOT INITIAL OR f-addr IS NOT INITIAL OR cf-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      say( iv_t = iv_t iv_ok = abap_false iv_msg = lv_msg ).
    ELSE.
      say( iv_t = iv_t iv_ok = abap_true iv_msg = `` ).
    ENDIF.
  ENDMETHOD.

  METHOD try_ie.
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = mv_c228 %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `SP` StateReg = iv_reg
                                           ValidFrom = '20260901' ValidTo = '20261231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-ie INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-ie IS NOT INITIAL OR f-ie IS NOT INITIAL OR cf-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
      say( iv_t = iv_t iv_ok = abap_false iv_msg = lv_msg ).
    ELSE.
      say( iv_t = iv_t iv_ok = abap_true iv_msg = `` ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @mv_c228.

    out->write( |--- ORG-VAL-003: descricao e perfil obrigatorios (Raiz) ---| ).
    try_root( iv_code = `RULE0001` iv_descr = `` iv_profile = `PROP` ).
    try_root( iv_code = `RULE0001` iv_descr = `Teste` iv_profile = `` ).

    out->write( |--- ORG-VAL-004/006: o CNPJ so aceita raiz ATIVA ---| ).
    try_root( iv_code = `RULE0002` iv_descr = `Teste` iv_profile = `PROP` ).
    DATA(lv_base) = `RULE00020001`.
    DATA(lv_cnpj) = lv_base && zcl_txo_cnpj=>compute_check_digits( lv_base ).
    try_cnpj( iv_cnpj = lv_cnpj iv_t = `CNPJ em raiz N (nao ativa)         ` ).
    UPDATE ztxo_root SET status = 'A' WHERE root_cnpj = 'RULE0002'.
    COMMIT WORK.
    try_cnpj( iv_cnpj = lv_cnpj iv_t = `CNPJ em raiz A (ativa)             ` ).

    out->write( |--- ORG-VAL-023: municipio pertence a UF (endereco do 0228, UF SP) ---| ).
    try_addr( iv_mun = `3304557` iv_t = `municipio do RJ em endereco de SP    ` ).
    try_addr( iv_mun = `3550308` iv_t = `municipio de SP em endereco de SP    ` ).

    out->write( |--- ORG-VAL-012: formato da IE por UF (lista IE_FORMAT) ---| ).
    try_ie( iv_reg = `ABC` iv_t = `sem lista IE_FORMAT: IE ABC           ` ).
    DELETE FROM ztxo_ie WHERE cnpj_uuid = @mv_c228 AND uf = 'SP'.
    COMMIT WORK.
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      CREATE FIELDS ( ListName Code Description )
      WITH VALUE #( ( %cid = 'L1' %is_draft = if_abap_behv=>mk-off ListName = `IE_FORMAT` Code = `SP` Description = `\d{9}` ) )
      MAPPED DATA(ml) FAILED DATA(fl) REPORTED DATA(rl).
    COMMIT ENTITIES.
    try_ie( iv_reg = `ABC`       iv_t = `com IE_FORMAT SP (9 digitos): ABC   ` ).
    try_ie( iv_reg = `123456789012` iv_t = `IE_FORMAT SP: 12 digitos            ` ).

    " Limpeza: tudo que o teste criou
    DELETE FROM ztxo_ie    WHERE cnpj_uuid = @mv_c228 AND uf = 'SP'.
    DELETE FROM ztxo_addr  WHERE cnpj_uuid = @mv_c228.
    DELETE FROM ztxo_codelist WHERE list_name = 'IE_FORMAT' AND code = 'ZZ'.
    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj_root = 'RULE0002' INTO TABLE @DATA(lt_t).
    LOOP AT lt_t INTO DATA(ls_t).
      DELETE FROM ztxo_cnpj WHERE cnpj_uuid = @ls_t-cnpj_uuid.
    ENDLOOP.
    DELETE FROM ztxo_root WHERE root_cnpj = 'RULE0002' OR root_cnpj = 'RULE0001'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_r).
    SELECT COUNT( * ) FROM ztxo_cnpj INTO @DATA(lv_c).
    SELECT COUNT( * ) FROM ztxo_addr INTO @DATA(lv_a).
    out->write( |Limpeza: raizes { lv_r } (antes 1), CNPJs { lv_c } (antes 2), enderecos { lv_a } (antes 1)| ).
  ENDMETHOD.

ENDCLASS.

