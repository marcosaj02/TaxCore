CLASS lsc_zr_txo_region DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_region IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'REGION' iv_key_field = 'REGIONUUID' iv_action = 'CREATE' it_rows = create-reg ).
    zcl_txo_audit=>log_rows( iv_type = 'REGION' iv_key_field = 'REGIONUUID' iv_action = 'UPDATE' it_rows = update-reg ).
    zcl_txo_audit=>log_rows( iv_type = 'REGION' iv_key_field = 'REGIONUUID' iv_action = 'DELETE' it_rows = delete-reg ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Reg DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Reg RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Reg~SetDefaults.

    METHODS ValidateRegion FOR VALIDATE ON SAVE
      IMPORTING keys FOR Reg~ValidateRegion.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Reg~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Reg RESULT result.
ENDCLASS.


CLASS lhc_Reg IMPLEMENTATION.

  METHOD get_global_authorizations.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                                    THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetDefaults.
    READ ENTITIES OF zr_txo_region IN LOCAL MODE
      ENTITY Reg FIELDS ( Country IsActive ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reg).

    MODIFY ENTITIES OF zr_txo_region IN LOCAL MODE
      ENTITY Reg UPDATE FIELDS ( Country IsActive )
      WITH VALUE #( FOR r IN lt_reg
                    ( %tky     = r-%tky
                      Country  = COND #( WHEN r-Country  IS INITIAL THEN 'BR' ELSE r-Country )
                      IsActive = COND #( WHEN r-IsActive IS INITIAL THEN 'X'  ELSE r-IsActive ) ) ).
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_region IN LOCAL MODE
      ENTITY Reg FIELDS ( RegionUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'REGION' iv_uuid = r-RegionUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD ValidateRegion.
    DATA lv_text TYPE string.
    DATA lv_cnt  TYPE i.

    READ ENTITIES OF zr_txo_region IN LOCAL MODE
      ENTITY Reg FIELDS ( Country Region RegionName IsActive ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reg).

    LOOP AT lt_reg ASSIGNING FIELD-SYMBOL(<r>).
      CLEAR lv_text.
      IF NOT matches( val = |{ <r>-Country }| pcre = `[A-Z]{2,3}` ).
        lv_text = `País: use 2 ou 3 letras (ex.: BR).`.
      ELSEIF NOT matches( val = |{ <r>-Region }| pcre = `[0-9A-Z]{1,3}` ).
        lv_text = `Região: até 3 letras ou números.`.
      ELSEIF <r>-Country = 'BR' AND find( val = `,AC,AL,AM,AP,BA,CE,DF,ES,GO,MA,MG,MS,MT,PA,PB,PE,PI,PR,RJ,RN,RO,RR,RS,SC,SE,SP,TO,` sub = |,{ <r>-Region },| ) < 0.
        lv_text = `Para o Brasil, use uma das 27 UFs.`.
      ELSEIF <r>-IsActive IS INITIAL AND zcl_txo_del_guard=>reason( iv_entity = 'REGION' iv_uuid = <r>-RegionUuid ) IS NOT INITIAL.
        lv_text = `Região em uso: não pode ser desativada.`.
      ELSEIF <r>-RegionName IS INITIAL.
        lv_text = `Informe o nome da região.`.
      ELSEIF <r>-IsActive IS NOT INITIAL AND <r>-IsActive <> 'X'.
        lv_text = `Ativo: use X ou deixe vazio.`.
      ELSE.
        SELECT COUNT( * ) FROM ztxo_region
          WHERE country     = @<r>-Country
            AND region      = @<r>-Region
            AND region_uuid <> @<r>-RegionUuid
          INTO @lv_cnt.
        IF lv_cnt > 0.
          lv_text = `Região já cadastrada para o país.`.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = <r>-%tky ) TO failed-reg.
        APPEND VALUE #( %tky = <r>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text ) ) TO reported-reg.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

