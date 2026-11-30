CLASS zcl_txo_uisim_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.

    METHODS fc
      IMPORTING iv TYPE abp_behv_op_perm
      RETURNING VALUE(rv) TYPE string.
    METHODS region_cycle.
    METHODS comp_features.
ENDCLASS.


CLASS zcl_txo_uisim_check IMPLEMENTATION.

  METHOD fc.
    rv = COND #( WHEN iv = if_abap_behv=>fc-o-enabled THEN `habilitado` ELSE `DESABILITADO` ).
  ENDMETHOD.

  METHOD region_cycle.
    mo_out->write( |=== Ciclo de rascunho da Regiao (o que a tela faz) ===| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      CREATE FIELDS ( Country Region RegionName )
      WITH VALUE #( ( %cid = 'D1' %is_draft = if_abap_behv=>mk-on Country = `AR` Region = `Y88` RegionName = `Regiao em rascunho` ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_region_d WHERE region = 'Y88' INTO @DATA(n_d).
    SELECT COUNT( * ) FROM ztxo_region   WHERE region = 'Y88' INTO @DATA(n_a).
    mo_out->write( |1. criar rascunho: no rascunho { n_d }, no ativo { n_a } (esperado 1 e 0)| ).
    IF m-reg IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_uuid) = m-reg[ 1 ]-RegionUuid.

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Prepare FROM VALUE #( ( %key-RegionUuid = lv_uuid ) )
      FAILED DATA(fp) REPORTED DATA(rp).
    mo_out->write( |2. preparar rascunho valido: falhas { lines( fp-reg ) } (esperado 0)| ).
    COMMIT ENTITIES.

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Activate FROM VALUE #( ( %cid = `A1` %key-RegionUuid = lv_uuid ) )
      MAPPED DATA(ma) FAILED DATA(fa) REPORTED DATA(ra).
    COMMIT ENTITIES RESPONSE OF zr_txo_region FAILED DATA(cfa) REPORTED DATA(cra).
    SELECT COUNT( * ) FROM ztxo_region_d WHERE region = 'Y88' INTO @n_d.
    SELECT COUNT( * ) FROM ztxo_region   WHERE region = 'Y88' INTO @n_a.
    mo_out->write( |3. ativar: no rascunho { n_d }, no ativo { n_a } (esperado 0 e 1); falhas { lines( fa-reg ) + lines( cfa-reg ) }| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Edit FROM VALUE #( ( %cid = `E1` %key-RegionUuid = lv_uuid %param-preserve_changes = abap_false ) )
      FAILED DATA(fe) REPORTED DATA(re).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_region_d WHERE region = 'Y88' INTO @n_d.
    mo_out->write( |4. editar: rascunho aberto { n_d } (esperado 1)| ).
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      UPDATE FIELDS ( RegionName )
      WITH VALUE #( ( RegionUuid = lv_uuid %is_draft = if_abap_behv=>mk-on RegionName = `Nome alterado no rascunho` ) )
      FAILED DATA(fu) REPORTED DATA(ru).
    COMMIT ENTITIES.
    SELECT SINGLE region_name FROM ztxo_region WHERE region_uuid = @lv_uuid INTO @DATA(lv_name1).
    mo_out->write( |   enquanto em rascunho, o ativo ainda diz: { lv_name1 } (esperado o nome antigo)| ).
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Activate FROM VALUE #( ( %cid = `A1` %key-RegionUuid = lv_uuid ) )
      FAILED DATA(fa2) REPORTED DATA(ra2).
    COMMIT ENTITIES.
    SELECT SINGLE region_name FROM ztxo_region WHERE region_uuid = @lv_uuid INTO @DATA(lv_name2).
    mo_out->write( |   depois de ativar: { lv_name2 } (esperado Nome alterado no rascunho)| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Edit FROM VALUE #( ( %cid = `E2` %key-RegionUuid = lv_uuid %param-preserve_changes = abap_false ) )
      FAILED DATA(fe2) REPORTED DATA(re2).
    COMMIT ENTITIES.
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      UPDATE FIELDS ( RegionName )
      WITH VALUE #( ( RegionUuid = lv_uuid %is_draft = if_abap_behv=>mk-on RegionName = `Vai ser descartado` ) )
      FAILED DATA(fu2) REPORTED DATA(ru2).
    COMMIT ENTITIES.
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      EXECUTE Discard FROM VALUE #( ( %key-RegionUuid = lv_uuid ) )
      FAILED DATA(fd) REPORTED DATA(rd).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_region_d WHERE region = 'Y88' INTO @n_d.
    SELECT SINGLE region_name FROM ztxo_region WHERE region_uuid = @lv_uuid INTO @DATA(lv_name3).
    mo_out->write( |5. descartar: rascunho { n_d } (esperado 0); ativo continua { lv_name3 } (esperado Nome alterado no rascunho)| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      CREATE FIELDS ( Country Region RegionName )
      WITH VALUE #( ( %cid = 'D2' %is_draft = if_abap_behv=>mk-on Country = `BR` Region = `QQ` RegionName = `Fora das 27 UFs` ) )
      MAPPED DATA(m2) FAILED DATA(f2) REPORTED DATA(r2).
    COMMIT ENTITIES.
    IF m2-reg IS NOT INITIAL.
      DATA(lv_uuid2) = m2-reg[ 1 ]-RegionUuid.
      MODIFY ENTITIES OF zr_txo_region ENTITY Reg
        EXECUTE Prepare FROM VALUE #( ( %key-RegionUuid = lv_uuid2 ) )
        FAILED DATA(fp2) REPORTED DATA(rp2).
      DATA(lv_msg) = ``.
      LOOP AT rp2-reg INTO DATA(ls_rp) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_rp-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      mo_out->write( |6. preparar rascunho invalido (BR/QQ): falhas { lines( fp2-reg ) } (esperado >= 1): { lv_msg }| ).
      ROLLBACK ENTITIES.
      MODIFY ENTITIES OF zr_txo_region ENTITY Reg
        EXECUTE Discard FROM VALUE #( ( %key-RegionUuid = lv_uuid2 ) )
        FAILED DATA(fd2) REPORTED DATA(rd2).
      COMMIT ENTITIES.
    ENDIF.

    DELETE FROM ztxo_region_d WHERE region = 'Y88' OR region = 'QQ'.
    DELETE FROM ztxo_region   WHERE region = 'Y88'.
  ENDMETHOD.

  METHOD comp_features.
    mo_out->write( |=== Botao Excluir da Empresa (em uso x sem uso) ===| ).
    SELECT company_code, comp_uuid FROM ztxo_comp ORDER BY company_code INTO TABLE @DATA(lt_c).
    LOOP AT lt_c INTO DATA(ls_c).
      GET PERMISSIONS ONLY INSTANCE FEATURES ENTITY zr_txo_comp
        FROM VALUE #( ( CompUuid = ls_c-comp_uuid %is_draft = if_abap_behv=>mk-off ) )
        REQUEST VALUE #( %delete = if_abap_behv=>mk-on )
        RESULT DATA(res) FAILED DATA(fres) REPORTED DATA(rres).
      IF lines( res-instances ) = 0.
        CONTINUE.
      ENDIF.
      mo_out->write( |Empresa { ls_c-company_code }: excluir { fc( res-instances[ 1 ]-%delete ) }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    region_cycle( ).
    comp_features( ).
  ENDMETHOD.

ENDCLASS.

