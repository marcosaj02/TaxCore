@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Listas técnicas'
@Search.searchable: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TXO_VH_LISTNAME
  as select from ztxo_codelist
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Lista'
  key list_name as ListName
}
group by
  list_name
