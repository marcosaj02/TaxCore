CLASS lhc_Approval DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Approval RESULT result.
ENDCLASS.


CLASS lhc_Approval IMPLEMENTATION.

  METHOD get_global_authorizations.
    " A solicitação é criada e decidida só pelas ações do CNPJ (por EML). A tela não tem
    " create nem update: a projeção não os expõe. Quem pode aprovar é verificado na ação do CNPJ.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

