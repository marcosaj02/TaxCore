CLASS zcl_txo_del_guard DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Regras de exclusão: devolve o motivo pelo qual o registro NÃO pode ser excluído
    " (vazio = pode excluir). Lê o banco (registro já salvo). Rascunho novo (ainda não
    " salvo) nunca está no banco e, portanto, sempre pode ser descartado.
    CLASS-METHODS reason
      IMPORTING iv_entity        TYPE clike
                iv_uuid          TYPE sysuuid_x16
      RETURNING VALUE(rv_reason) TYPE string.

    " Filho do CNPJ (IE, IM, endereço, responsável, vínculos): não exclui com o CNPJ pai
    " pendente de aprovação (V), inativo (I) ou substituído (S).
    CLASS-METHODS child_reason
      IMPORTING iv_cnpj_uuid     TYPE sysuuid_x16
                iv_status        TYPE clike DEFAULT ''
                iv_draft         TYPE abap_boolean DEFAULT abap_false
      RETURNING VALUE(rv_reason) TYPE string.
ENDCLASS.


CLASS zcl_txo_del_guard IMPLEMENTATION.

  METHOD child_reason.
    " Rascunho nunca ativado pode ser excluído.
    IF iv_draft = abap_true.
      RETURN.
    ENDIF.
    " Fiscal, item 11: registro aprovado ou em uso não é excluído (nem com o CNPJ ativo).
    IF iv_status IS NOT INITIAL AND iv_status <> 'N'.
      rv_reason = `Registro já aprovado: encerre a vigência.`.
      RETURN.
    ENDIF.
    SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @iv_cnpj_uuid INTO @DATA(lv_st).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    CASE lv_st.
      WHEN 'V'.
        rv_reason = `CNPJ pendente de aprovação.`.
      WHEN 'I'.
        rv_reason = `CNPJ inativo.`.
      WHEN 'S'.
        rv_reason = `Versão do CNPJ já substituída.`.
    ENDCASE.
  ENDMETHOD.


  METHOD reason.
    DATA lv_cnt TYPE i.

    CASE to_upper( CONV string( iv_entity ) ).

      WHEN 'COMP'.
        SELECT SINGLE company_code FROM ztxo_comp WHERE comp_uuid = @iv_uuid INTO @DATA(lv_comp).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        SELECT COUNT( * ) FROM ztxo_plant WHERE company_code = @lv_comp INTO @lv_cnt.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_cctr WHERE company_code = @lv_comp INTO @lv_cnt.
        ENDIF.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_orgmap WHERE company_code = @lv_comp INTO @lv_cnt.
        ENDIF.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_acclink WHERE company_code = @lv_comp INTO @lv_cnt.
        ENDIF.
        IF lv_cnt > 0.
          rv_reason = `Empresa em uso por centros, centros de custo ou vínculos.`.
        ENDIF.

      WHEN 'PLANT'.
        SELECT SINGLE plant FROM ztxo_plant WHERE plant_uuid = @iv_uuid INTO @DATA(lv_plant).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        SELECT COUNT( * ) FROM ztxo_orgmap WHERE plant = @lv_plant INTO @lv_cnt.
        IF lv_cnt > 0.
          rv_reason = `Centro em uso em vínculo SAP.`.
        ENDIF.

      WHEN 'CCTR'.
        SELECT SINGLE controlling_area, cost_center FROM ztxo_cctr WHERE cctr_uuid = @iv_uuid INTO @DATA(ls_cc).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        SELECT COUNT( * ) FROM ztxo_acclink
          WHERE controlling_area = @ls_cc-controlling_area AND cost_center = @ls_cc-cost_center INTO @lv_cnt.
        IF lv_cnt > 0.
          rv_reason = `Centro de custo em uso em vínculo contábil.`.
        ENDIF.

      WHEN 'GLAC'.
        SELECT SINGLE chart_of_accounts FROM ztxo_glac WHERE glac_uuid = @iv_uuid INTO @DATA(lv_chart).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        SELECT COUNT( * ) FROM ztxo_acclink WHERE chart_of_accounts = @lv_chart INTO @lv_cnt.
        IF lv_cnt > 0.
          SELECT COUNT( * ) FROM ztxo_glac WHERE chart_of_accounts = @lv_chart AND glac_uuid <> @iv_uuid INTO @lv_cnt.
          IF lv_cnt = 0.
            rv_reason = `Última conta de um plano em uso em vínculo contábil.`.
          ENDIF.
        ENDIF.

      WHEN 'REGION'.
        SELECT SINGLE region FROM ztxo_region WHERE region_uuid = @iv_uuid INTO @DATA(lv_reg).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        " As colunas UF das tabelas têm 2 posições: região de 3 posições não é referenciada por elas.
        IF strlen( condense( CONV string( lv_reg ) ) ) > 2.
          RETURN.
        ENDIF.
        DATA lv_uf2 TYPE c LENGTH 2.
        lv_uf2 = lv_reg.
        SELECT COUNT( * ) FROM ztxo_ie WHERE uf = @lv_uf2 INTO @lv_cnt.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_addr WHERE uf = @lv_uf2 INTO @lv_cnt.
        ENDIF.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_cnpj WHERE uf = @lv_uf2 INTO @lv_cnt.
        ENDIF.
        IF lv_cnt = 0.
          SELECT COUNT( * ) FROM ztxo_plant WHERE uf = @lv_uf2 INTO @lv_cnt.
        ENDIF.
        IF lv_cnt > 0.
          rv_reason = `Região em uso por CNPJ, IE, endereço ou centro.`.
        ENDIF.

      WHEN 'ROOT'.
        SELECT COUNT( * ) FROM ztxo_cnpj WHERE root_uuid = @iv_uuid INTO @lv_cnt.
        IF lv_cnt > 0.
          rv_reason = `Raiz com CNPJ cadastrado.`.
        ENDIF.

      WHEN 'CNPJ'.
        SELECT SINGLE status FROM ztxo_cnpj WHERE cnpj_uuid = @iv_uuid INTO @DATA(lv_st).
        IF sy-subrc = 0 AND lv_st <> 'N'.
          rv_reason = `Só CNPJ novo (N) pode ser excluído; use Inativar.`.
        ENDIF.

      WHEN 'CODELIST'.
        SELECT SINGLE list_name FROM ztxo_codelist WHERE cl_uuid = @iv_uuid INTO @DATA(lv_list).
        IF sy-subrc = 0 AND ( lv_list = 'PARAM_CODE' OR lv_list = 'PARAM_CRITICAL' ).
          rv_reason = `Lista que define parâmetros não pode ter itens excluídos.`.
        ENDIF.

        IF rv_reason IS INITIAL.
          " ORG-VAL-042: código em uso pelos cadastros não pode ser excluído.
          SELECT SINGLE list_name, code FROM ztxo_codelist WHERE cl_uuid = @iv_uuid INTO @DATA(ls_cl).
          IF sy-subrc = 0.
            CLEAR lv_cnt.
            CASE ls_cl-list_name.
              WHEN 'ADDR_TYPE'.
                DATA lv_t_ad TYPE ztxo_addr-addr_type.
                lv_t_ad = ls_cl-code.
                IF lv_t_ad = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_addr WHERE addr_type = @lv_t_ad INTO @lv_cnt.
                ENDIF.
              WHEN 'LEDGER'.
                DATA lv_t_lg TYPE ztxo_acclink-ledger.
                lv_t_lg = ls_cl-code.
                IF lv_t_lg = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_acclink WHERE ledger = @lv_t_lg INTO @lv_cnt.
                ENDIF.
              WHEN 'LEGAL_NATURE'.
                DATA lv_t_ln TYPE ztxo_cnpj-legal_nature.
                lv_t_ln = ls_cl-code.
                IF lv_t_ln = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_cnpj WHERE legal_nature = @lv_t_ln INTO @lv_cnt.
                ENDIF.
              WHEN 'TAX_REGIME'.
                DATA lv_t_tr TYPE ztxo_cnpj-tax_regime.
                lv_t_tr = ls_cl-code.
                IF lv_t_tr = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_cnpj WHERE tax_regime = @lv_t_tr INTO @lv_cnt.
                ENDIF.
              WHEN 'SIGNAT_ROLE'.
                DATA lv_t_sr TYPE ztxo_signat-role_code.
                lv_t_sr = ls_cl-code.
                IF lv_t_sr = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_signat WHERE role_code = @lv_t_sr INTO @lv_cnt.
                ENDIF.
              WHEN 'PARAM_DTYPE'.
                DATA lv_t_pd TYPE ztxo_param-data_type.
                lv_t_pd = ls_cl-code.
                IF lv_t_pd = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_param WHERE data_type = @lv_t_pd INTO @lv_cnt.
                ENDIF.
              WHEN 'SCOPE_TYPE'.
                DATA lv_t_sc TYPE ztxo_param-scope_type.
                lv_t_sc = ls_cl-code.
                IF lv_t_sc = ls_cl-code.
                  SELECT COUNT( * ) FROM ztxo_param WHERE scope_type = @lv_t_sc INTO @lv_cnt.
                ENDIF.
            ENDCASE.
            IF lv_cnt > 0.
              rv_reason = `Código em uso: não pode ser excluído.`.
            ENDIF.
          ENDIF.
        ENDIF.

      WHEN 'PARAM'.
        SELECT SINGLE param_code, status FROM ztxo_param WHERE par_uuid = @iv_uuid INTO @DATA(ls_par).
        IF sy-subrc = 0 AND ls_par-status <> 'N' AND zcl_txo_status=>is_critical_param( ls_par-param_code ) = abap_true.
          rv_reason = `Parâmetro crítico em vigor ou em aprovação não pode ser excluído.`.
        ENDIF.

    ENDCASE.
  ENDMETHOD.

ENDCLASS.

