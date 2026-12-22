function R = uuv_eul2rotm(eul)
%UUV_EUL2ROTM  Rotation matrix from ZYX Euler angles.
%   R = uuv_eul2rotm([psi theta phi]) returns R = Rz(psi)*Ry(theta)*Rx(phi),
%   which rotates vectors from the rotated (e.g. body) frame into the
%   reference (e.g. world) frame. Angles in rad, yaw first, as eul2rotm(eul, 'ZYX').
%#codegen
cz = cos(eul(1)); sz = sin(eul(1));
cy = cos(eul(2)); sy = sin(eul(2));
cx = cos(eul(3)); sx = sin(eul(3));
R = [cy*cz, sy*sx*cz - sz*cx, sy*cx*cz + sz*sx;
     cy*sz, sy*sx*sz + cz*cx, sy*cx*sz - cz*sx;
     -sy,   cy*sx,            cy*cx];
end
