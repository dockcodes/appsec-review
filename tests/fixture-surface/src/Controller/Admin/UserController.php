<?php

namespace App\Controller\Admin;

use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\IsGranted;

#[Route('/admin/users')]
#[IsGranted('ROLE_ADMIN')]
final class UserController extends AbstractController
{
    #[Route('/{id}', name: 'admin_user_show', methods: ['GET'])]
    public function show(int $id): Response
    {
        return $this->json([]);
    }

    #[Route('/{id}/role', name: 'admin_user_role', methods: ['POST', 'PUT'])]
    public function changeRole(int $id): Response
    {
        return $this->json([]);
    }
}
