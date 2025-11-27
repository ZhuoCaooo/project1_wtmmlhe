lb = -5;
ub = 5;
n = 1000;
[psi,x] = gauswavf(lb,ub,n,2);
plot(x,psi)
title('Order 2nd Gaussian Wavelet')
grid on