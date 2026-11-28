<?php

namespace App\Twig\Components;

use App\Entity\Invoice;
use Symfony\UX\LiveComponent\Attribute\AsLiveComponent;
use Symfony\UX\LiveComponent\Attribute\LiveProp;

#[AsLiveComponent]
class InvoiceEditor
{
    #[LiveProp(writable: true)]
    public ?int $customerId = null;

    #[LiveProp]
    public Invoice $invoice;
}
