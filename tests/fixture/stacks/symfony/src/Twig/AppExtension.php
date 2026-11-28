<?php

namespace App\Twig;

use Twig\Extension\AbstractExtension;
use Twig\TwigFilter;

class AppExtension extends AbstractExtension
{
    public function getFilters(): array
    {
        return [
            new TwigFilter('badge', [$this, 'badge'], ['is_safe' => ['html']]),
            new TwigFilter('money', [$this, 'money']),
        ];
    }
}
