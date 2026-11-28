<?php

namespace App\Controller;

use App\Entity\Report;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;

class ReportController extends AbstractController
{
    #[Route('/reports', name: 'reports')]
    public function index(Request $request, EntityManagerInterface $em): Response
    {
        $status = $request->query->get('status');
        $rows = $em->createQuery("SELECT r FROM App\Entity\Report r WHERE r.status = '$status'")->getResult();
        $safe = $em->createQuery('SELECT r FROM App\Entity\Report r WHERE r.status = :s')->setParameter('s', $status)->getResult();
        $qb = $em->getRepository(Report::class)->createQueryBuilder('r')
            ->addOrderBy('r.' . $request->query->get('sort'), 'ASC');
        $total = $em->getConnection()->fetchOne('SELECT COUNT(*) FROM report WHERE owner = ' . $this->getUser()->getId());
        $count = $em->getConnection()->fetchOne('SELECT COUNT(*) FROM report WHERE owner = ?', [$this->getUser()->getId()]);

        return $this->render('report/show.html.twig', ['rows' => $rows, 'safe' => $safe, 'qb' => $qb, 'total' => $total, 'count' => $count]);
    }
}
