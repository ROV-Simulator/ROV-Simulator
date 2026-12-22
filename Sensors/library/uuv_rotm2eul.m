function eul = uuv_rotm2eul(R)
%UUV_ROTM2EUL  ZYX Euler angles from a rotation matrix.
%   eul = uuv_rotm2eul(R) returns [psi theta phi] (rad) with R = Rz(psi)*Ry(theta)*Rx(phi),
%   the inverse of uuv_eul2rotm, as rotm2eul(R, 'ZYX'). At theta = +-90 deg
%   (gimbal lock) yaw is set to zero and the roll absorbs the rotation.
%#codegen
sy = sqrt(R(1,1)^2 + R(2,1)^2);
if sy > 10*eps
    eul = [atan2(R(2,1), R(1,1)), atan2(-R(3,1), sy), atan2(R(3,2), R(3,3))];
else
    eul = [0, atan2(-R(3,1), sy), atan2(-R(2,3), R(2,2))];
end
end
