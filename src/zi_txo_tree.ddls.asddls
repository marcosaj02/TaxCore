@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Hierarquia organizacional'
define hierarchy ZI_TXO_TREE
  as parent child hierarchy(
    source ZI_TXO_TREE_NODE
    child to parent association _Parent
    start where ParentId = ''
    siblings order by NodeText ascending
  )
{
  key NodeId,
      ParentId,
      NodeType,
      NodeText,
      Code,
      Status
}
