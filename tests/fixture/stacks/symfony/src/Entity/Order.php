<?php

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;

#[ApiResource(security: "is_granted('ROLE_USER')")]
class Order
{
    public ?int $id = null;
}
