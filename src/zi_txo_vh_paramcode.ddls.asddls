@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Código do parâmetro'
@Search.searchable: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TXO_VH_PARAMCODE
  as select from ztxo_codelist
{
      @ObjectModel.text.element: [ 'Description' ]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Parâmetro'
  key cast( code as abap.char( 40 ) ) as Code,

      @Search.defaultSearchElement: true
      @Semantics.text: true
      @EndUserText.label: 'Descrição'
      description                     as Description,

      @UI.hidden: true
      sort_no                         as SortNo
}
where
      list_name = 'PARAM_CODE'
  and is_active = 'X'
