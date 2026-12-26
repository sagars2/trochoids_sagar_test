/*********************************************************************
    The Clear BSD License

    Copyright (c) 2023, AirLab
    All rights reserved.

    Redistribution and use in source and binary forms, with or without
    modification, are permitted (subject to the limitations in the disclaimer
    below) provided that the following conditions are met:

        * Redistributions of source code must retain the above copyright notice,
        this list of conditions and the following disclaimer.

        * Redistributions in binary form must reproduce the above copyright
        notice, this list of conditions and the following disclaimer in the
        documentation and/or other materials provided with the distribution.

        * Neither the name of the copyright holder nor the names of its
        contributors may be used to endorse or promote products derived from this
        software without specific prior written permission.

    NO EXPRESS OR IMPLIED LICENSES TO ANY PARTY'S PATENT RIGHTS ARE GRANTED BY
    THIS LICENSE. THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND
    CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
    LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A
    PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR
    CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
    EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
    PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR
    BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER
    IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
    ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
    POSSIBILITY OF SUCH DAMAGE.
*********************************************************************/

/* Authors: Sagar Sachdev, Brady Moon, Jay Patrikar */

#include "trochoids/trochoid_utils.h"

#include <cmath>
#include <limits>

typedef std::vector<std::tuple<double, double, double>> Path;

double trochoids::WrapTo2Pi(double a1)
{
  return a1 - 2*M_PI * floor(a1 / (2*M_PI));
}

double trochoids::WrapToPi(double a1)
{
  int m = static_cast<int>(a1 / (2*M_PI));
  a1 = a1 - m*2*M_PI;
  if (a1 > M_PI)
    a1 -= 2.0*M_PI;
  else if (a1 < -M_PI)
    a1 +=2.0*M_PI;
  return a1;
}

static trochoids::Trochoid make_solver(const trochoids::XYZPsiState &s1,
                                       const trochoids::XYZPsiState &s2,
                                       const double *wind,
                                       double v,
                                       double max_kappa)
{
    trochoids::Trochoid trochoid;
    trochoid.problem = {{s1.x, s1.y, s1.psi}, {s2.x, s2.y, s2.psi}, {wind[0], wind[1]}, max_kappa, v};
    return trochoid;
}

// Appends the path with altitude changing linearly over the horizontal distance
static bool append_path(const Path &path, double z1, double z2, std::vector<trochoids::XYZPsiState> &path_out)
{
    if (path.empty())
        return false;

    const size_t first = path_out.size();
    double x_prev = std::get<0>(path[0]), y_prev = std::get<1>(path[0]), travelled = 0;
    for (const auto &[x, y, psi] : path)
    {
        travelled += sqrt((x - x_prev)*(x - x_prev) + (y - y_prev)*(y - y_prev));
        path_out.push_back({x, y, travelled, psi});
        x_prev = x;
        y_prev = y;
    }
    const double slope = travelled > 0 ? (z2 - z1) / travelled : 0;
    for (size_t i = first; i < path_out.size(); i++)
        path_out[i].z = z1 + slope * path_out[i].z;
    path_out.back().z = z2;
    return true;
}

bool trochoids::get_trochoid_path_numerical(const XYZPsiState &s1,
                                            const XYZPsiState &s2,
                                            std::vector<XYZPsiState> &extended_path_out,
                                            const double *wind,
                                            double v,
                                            double max_kappa,
                                            bool exhaustive_solve_only,
                                            double waypoint_distance)
{
    if (!std::isfinite(s1.z) || !std::isfinite(s2.z))
        return false;
    Trochoid trochoid = make_solver(s1, s2, wind, v, max_kappa);
    return append_path(trochoid.getTrochoidNumerical(exhaustive_solve_only, waypoint_distance),
                       s1.z, s2.z, extended_path_out);
}

// If waypoint distance is 0, then it will use the default waypoint distance
bool trochoids::get_trochoid_path(const XYZPsiState &s1,
                                const XYZPsiState &s2,
                                std::vector<XYZPsiState> &extended_path_out,
                                const double *wind,
                                double v,
                                double max_kappa,
                                double waypoint_distance)
{
    if (!std::isfinite(s1.z) || !std::isfinite(s2.z))
        return false;
    Trochoid trochoid = make_solver(s1, s2, wind, v, max_kappa);
    return append_path(trochoid.getTrochoid(waypoint_distance), s1.z, s2.z, extended_path_out);
}

double trochoids::get_length(const XYZPsiState &s1,
                             const XYZPsiState &s2,
                             const double *wind,
                             double v,
                             double max_kappa)
{
    std::vector<XYZPsiState> path;
    if (!get_trochoid_path(s1, s2, path, wind, v, max_kappa))
        return std::numeric_limits<double>::infinity();
    return get_length(path);
}

double trochoids::get_length(const std::vector<XYZPsiState> &path)
{
    double length = 0;
    for (size_t i = 1; i < path.size(); i++)
    {
        const double dx = path[i].x - path[i-1].x;
        const double dy = path[i].y - path[i-1].y;
        const double dz = path[i].z - path[i-1].z;
        length += sqrt(dx*dx + dy*dy + dz*dz);
    }
    return length;
}
