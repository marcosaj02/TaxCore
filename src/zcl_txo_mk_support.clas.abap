CLASS zcl_txo_mk_support DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_mk_support IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Cria (se ainda nao existirem) os cadastros de apoio que o usuario digitou nos vinculos do CNPJ 0147:
    " Centro 0001 (empresa T001), Centro de custo 123456664 (area 1000, empresa T001) e conta do plano SPED.
    SELECT COUNT( * ) FROM ztxo_plant WHERE plant = '0001' INTO @DATA(lv_p).
    IF lv_p = 0.
      MODIFY ENTITIES OF zr_txo_plant ENTITY Plant
        CREATE FIELDS ( Plant PlantName CompanyCode Uf ValidFrom )
        WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off Plant = `0001` PlantName = `Centro 0001`
                        CompanyCode = `T001` Uf = `SP` ValidFrom = '20260101' ) )
        MAPPED DATA(m1) FAILED DATA(f1) REPORTED DATA(r1).
      COMMIT ENTITIES RESPONSE OF zr_txo_plant FAILED DATA(cf1) REPORTED DATA(cr1).
      IF m1-plant IS INITIAL OR f1-plant IS NOT INITIAL OR cf1-plant IS NOT INITIAL.
        DATA(lv_m1) = ``.
        LOOP AT cr1-plant INTO DATA(ls_c1) WHERE %msg IS BOUND.
          lv_m1 = lv_m1 && ls_c1-%msg->if_message~get_text( ) && | |.
        ENDLOOP.
        ROLLBACK ENTITIES.
        out->write( |Centro 0001: nao criou. { lv_m1 }| ).
      ELSE.
        out->write( |Centro 0001 criado.| ).
      ENDIF.
    ELSE.
      out->write( |Centro 0001 ja existe.| ).
    ENDIF.

    SELECT COUNT( * ) FROM ztxo_cctr WHERE cost_center = '123456664' INTO @DATA(lv_c).
    IF lv_c = 0.
      MODIFY ENTITIES OF zr_txo_cctr ENTITY Cctr
        CREATE FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ValidFrom )
        WITH VALUE #( ( %cid = 'K1' %is_draft = if_abap_behv=>mk-off ControllingArea = `1000` CostCenter = `123456664`
                        CostCenterName = `Centro de custo 123456664` CompanyCode = `T001` ValidFrom = '20260101' ) )
        MAPPED DATA(m2) FAILED DATA(f2) REPORTED DATA(r2).
      COMMIT ENTITIES RESPONSE OF zr_txo_cctr FAILED DATA(cf2) REPORTED DATA(cr2).
      IF m2-cctr IS INITIAL OR f2-cctr IS NOT INITIAL OR cf2-cctr IS NOT INITIAL.
        DATA(lv_m2) = ``.
        LOOP AT cr2-cctr INTO DATA(ls_c2) WHERE %msg IS BOUND.
          lv_m2 = lv_m2 && ls_c2-%msg->if_message~get_text( ) && | |.
        ENDLOOP.
        ROLLBACK ENTITIES.
        out->write( |Centro de custo 123456664: nao criou. { lv_m2 }| ).
      ELSE.
        out->write( |Centro de custo 123456664 criado (area 1000).| ).
      ENDIF.
    ELSE.
      out->write( |Centro de custo 123456664 ja existe.| ).
    ENDIF.

    SELECT COUNT( * ) FROM ztxo_glac WHERE chart_of_accounts = 'SPED' INTO @DATA(lv_g).
    IF lv_g = 0.
      MODIFY ENTITIES OF zr_txo_glac ENTITY Glac
        CREATE FIELDS ( ChartOfAccounts GlAccount GlName ValidFrom )
        WITH VALUE #( ( %cid = 'G1' %is_draft = if_abap_behv=>mk-off ChartOfAccounts = `SPED` GlAccount = `1110000`
                        GlName = `Caixa (plano SPED)` ValidFrom = '20260101' ) )
        MAPPED DATA(m3) FAILED DATA(f3) REPORTED DATA(r3).
      COMMIT ENTITIES RESPONSE OF zr_txo_glac FAILED DATA(cf3) REPORTED DATA(cr3).
      IF m3-glac IS INITIAL OR f3-glac IS NOT INITIAL OR cf3-glac IS NOT INITIAL.
        DATA(lv_m3) = ``.
        LOOP AT cr3-glac INTO DATA(ls_c3) WHERE %msg IS BOUND.
          lv_m3 = lv_m3 && ls_c3-%msg->if_message~get_text( ) && | |.
        ENDLOOP.
        ROLLBACK ENTITIES.
        out->write( |Conta SPED/1110000: nao criou. { lv_m3 }| ).
      ELSE.
        out->write( |Conta SPED/1110000 criada.| ).
      ENDIF.
    ELSE.
      out->write( |Ja existe conta do plano SPED.| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.

