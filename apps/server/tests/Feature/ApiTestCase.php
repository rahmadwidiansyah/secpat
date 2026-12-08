<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

abstract class ApiTestCase extends TestCase
{
    use RefreshDatabase;

    protected function supervisor(array $attributes = []): User
    {
        return User::factory()->supervisor()->create($attributes);
    }

    protected function guardUser(array $attributes = []): User
    {
        return User::factory()->create([
            'role' => UserRole::Guard,
            'status' => UserStatus::Active,
            ...$attributes,
        ]);
    }

    protected function tokenFor(User $user, array $abilities): string
    {
        return $user->createToken('test', $abilities)->plainTextToken;
    }

    /**
     * Sanctum's request guard caches the resolved user for the lifetime of the
     * application instance. Test requests reuse that instance, so switching
     * bearer tokens within one test would otherwise keep the first user.
     */
    public function withToken(#[\SensitiveParameter] $token, $type = 'Bearer')
    {
        $this->app['auth']->forgetGuards();

        return parent::withToken($token, $type);
    }

    /**
     * @return array{0: User, 1: string}
     */
    protected function supervisorWithToken(): array
    {
        $user = $this->supervisor();

        return [$user, $this->tokenFor($user, ['role:supervisor'])];
    }

    /**
     * @return array{0: User, 1: string}
     */
    protected function guardWithToken(): array
    {
        $user = $this->guardUser();

        return [$user, $this->tokenFor($user, ['role:guard'])];
    }
}
