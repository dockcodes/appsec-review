<?php
namespace Acme\Component\Acme\Administrator\Model;

\defined('_JEXEC') or die;

use Joomla\CMS\MVC\Model\ListModel;
use Joomla\Database\ParameterType;

class ItemsModel extends ListModel
{
	protected function getListQuery()
	{
		$db     = $this->getDatabase();
		$query  = $db->getQuery(true);
		$search = $this->getState('filter.search');
		$state  = $this->getState('filter.state');
		$id     = $this->getState('filter.id');
		$query->select('a.*')->from($db->quoteName('#__acme_items', 'a'));
		$query->where('a.title LIKE ' . $search);
		$query->where("a.alias = '$search'");
		$query->where('a.state = ' . (int) $state);
		$query->where($db->quoteName('a.alias') . ' = ' . $db->quote($search));
		$query->where('a.id = :id')->bind(':id', $id, ParameterType::INTEGER);
		$db->setQuery('SELECT * FROM #__acme_items WHERE catid = ' . $this->getState('filter.catid'));
		return $query;
	}
}
