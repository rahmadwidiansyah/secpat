<?php

namespace Tests\Unit\Support\Geo;

use App\Support\Geo\Coordinates;
use Tests\TestCase;

class CoordinatesTest extends TestCase
{
    public function test_one_degree_of_latitude_is_about_111_km(): void
    {
        $this->assertEqualsWithDelta(111_195, Coordinates::haversineMeters(0, 0, 1, 0), 200);
    }

    public function test_same_point_is_zero(): void
    {
        $this->assertSame(0.0, Coordinates::haversineMeters(-7.05, 110.4, -7.05, 110.4));
    }
}
