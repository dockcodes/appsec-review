<?php

namespace App\Http\Requests;

use App\Models\Team;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreUserRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'email' => ['required', 'email', Rule::unique('users')->ignore($this->id)],
            'name' => ['required', 'string', Rule::unique('users', 'name')->ignore($this->user()->id)],
            'role_id' => ['required', 'exists:roles,id'],
            'team_id' => ['required', Rule::exists(Team::class, 'id')],
            'country_id' => ['required', 'exists:countries,id'],
            'plan' => ['required', Rule::in($this->user()->assignablePlans())],
            'settings' => 'nullable|array',
            'tags' => 'array:primary,secondary',
        ];
    }
}
