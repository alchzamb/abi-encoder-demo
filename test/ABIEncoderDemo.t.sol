// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "forge-std/Test.sol";
import "../src/ABIEncoderDemo.sol";

/// @title ABIEncoderDemoTest
/// @notice Comprehensive tests targeting 100% coverage for ABIEncoderDemo

contract ABIEncoderDemoTest is Test {
    //Objeto de tipo contrato ABIEncoderDemo
    ABIEncoderDemo private demo;

    /// @dev deploy a fresh contract before each test
    function setUp() external {
        //No necesitamos definir nada más, ya que no tenemos un constructor en el contrato ABIEncoderDemo
        demo = new ABIEncoderDemo();
    }

    // Invariant: es una regla que se debe seguir en el 100% de los casos en tu protocolo, no puede ser cambiada bajo ningún concepto
    // Invariant testing: es hacer testing para ver que los invariantes se están cumpliendo como tal

    //1._
    ///@dev independientemente de como pongamos los tokens en el parámetro de la función, se tienen que ordenar internamente
    function test_createPoolIdentifier_SameForBothTokenOrders() external view {
        address tokenA = address(0x1000);
        address tokenB = address(0x2000);
        uint24 fee = 3000;

        //Los creamos en orden deferente, y se debe ordernar internamente
        bytes32 idAB = demo.createPoolIdentifier(tokenA, tokenB, fee);
        bytes32 idBA = demo.createPoolIdentifier(tokenB, tokenA, fee);

        assertEq(idAB, idBA, "Tokens are not correctly sorted");
    }

    //2._
    function test_createPoolIdentifier_DifferentFeeDifferentId() external view {
        address tokenA = address(0x1000);
        address tokenB = address(0x2000);
        uint24 fee0 = 3000;
        uint24 fee1 = 500;
        bytes32 idLow = demo.createPoolIdentifier(tokenA, tokenB, fee0);
        bytes32 idHigh = demo.createPoolIdentifier(tokenB, tokenA, fee1);

        assertTrue(idLow != idHigh, "Differents fees must yield differents IDs");
    }

    //3._
    //Queremos verificar que en "encodeTradingPosition" el "positionId" y el "encodedData" están creados correctamente
    function test_encodeTradingPosition_ReturnsExpectedDataAndHash() external {
        address user = address(0x1234);
        address tokenIn = address(0xA1);
        address tokenOut = address(0xB2);
        uint256 amountIn = 1 ether; //ether = * 10^18 --> se refiere a cualquier token con 18 decimales
        uint256 minAmountOut = 2 ether;

        //Freeze block timestamp to a known value
        uint256 fixedTs = 1_700_000_000;
        vm.warp(fixedTs); //Nos movemos a este punto fijo en el tiempo

        (bytes32 positionId, bytes memory encodedData) =
            demo.encodeTradingPosition(user, tokenIn, tokenOut, amountIn, minAmountOut);

        bytes memory expected =
            abi.encodePacked(user, tokenIn, tokenOut, amountIn, minAmountOut, fixedTs);

        assertEq(encodedData, expected, "Encoded trading position mismatch");
        assertEq(positionId, keccak256(expected), "Position Id must be keccak of encodedData");
    }

    //4._
    //Verificamos que "encodeSwapData" hace bien la codificación, debe ser lo mismo que hacer paso a paso un encodePacked
    function test_encodeSwapData_EncodesPathAmountsDeadline() external view {
        address[] memory path = new address[](3);
        path[0] = address(0x1);
        path[1] = address(0x2);
        path[2] = address(0x3);

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 10;
        amounts[1] = 10;
        amounts[2] = 10;

        uint256 deadline = 999;

        bytes memory pathData;
        for (uint256 i; i < path.length; i++) {
            pathData = abi.encodePacked(pathData, path[i]);
        }

        bytes memory amountsData;
        for (uint256 i; i < amounts.length; i++) {
            amountsData = abi.encodePacked(amountsData, amounts[i]);
        }

        //Ahora el esperado:
        bytes memory expected = abi.encodePacked(pathData, amountsData, deadline);
        bytes memory actual = demo.encodeSwapData(path, amounts, deadline);

        //Comprobamos que sean iguales:
        assertEq(expected, actual, "Swap data encoding mismatch");
    }

    //5._
    //La longitud del path y de las amounts son iguales
    function test_encodeSwapData_RevertsOnLengthMismatch() external {
        address[] memory path = new address[](2);
        path[0] = address(0x1);
        path[1] = address(0x2);

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 10;
        //Longitud 2 y Longitud 1 no deberían coincidir

        vm.expectRevert(abi.encodeWithSignature("Error(string)", "Arrays length missmatch"));
        demo.encodeSwapData(path, amounts, 123);
    }

    //6._
    //Verificamos que "encodeLimitOrder" codifica los datos en el orden correcto y que el hash es el keccak256 de esos datos
    function test_encodeLimitOrder_ReturnsExpectedDataAndHash() external view {
        (bytes32 orderHash, bytes memory orderData) = demo.encodeLimitOrder(
            address(0x1), address(0x2), address(0x3), address(0x4), 1 ether, 2 ether, 7
        );

        bytes memory expected = abi.encodePacked(
            address(0x1),
            address(0x2),
            address(0x3),
            address(0x4),
            uint256(1 ether),
            uint256(2 ether),
            uint256(7),
            "LIMIT_ORDER_V1"
        );

        assertEq(orderData, expected, "Limit order data mismatch");
        assertEq(orderHash, keccak256(expected), "Order hash must be keccak of orderData");
        //20*4 (addresses) + 32*3 (uint256) + 14 ("LIMIT_ORDER_V1")
        assertEq(orderData.length, 190, "Unexpected limit order length");
    }

    //7._
    //Dos órdenes que solo se diferencian en el nonce deben tener hashes distintos
    function test_encodeLimitOrder_DifferentNonceDifferentHash() external view {
        (bytes32 hash1,) = demo.encodeLimitOrder(
            address(0x1), address(0x2), address(0x3), address(0x4), 1 ether, 2 ether, 1
        );
        (bytes32 hash2,) = demo.encodeLimitOrder(
            address(0x1), address(0x2), address(0x3), address(0x4), 1 ether, 2 ether, 2
        );

        assertTrue(hash1 != hash2, "Different nonce must yield different hash");
    }

    //8._ encodeYieldPosition: hash esperado
    function test_encodeYieldPosition_ReturnsExpectedHash() external view {
        address user = address(0x1234);
        bytes32 poolId = keccak256("POOL");
        uint256 amount = 100 ether;
        uint256 startTime = 1_700_000_000;

        bytes32 positionId = demo.encodeYieldPosition(user, poolId, amount, startTime);
        bytes32 expected =
            keccak256(abi.encodePacked(user, poolId, amount, startTime, "YIELD_POSITION"));

        assertEq(positionId, expected, "Yield position id mismatch");
    }

    //9._
    //Si cambia cualquier dato (aquí el startTime), el identificador debe cambiar
    function test_encodeYieldPosition_DifferentStartTimeDifferentId() external view {
        address user = address(0x1234);
        bytes32 poolId = keccak256("POOL");

        bytes32 id1 = demo.encodeYieldPosition(user, poolId, 100 ether, 1000);
        bytes32 id2 = demo.encodeYieldPosition(user, poolId, 100 ether, 1001);

        assertTrue(id1 != id2, "Different start time must yield different id");
    }

    //10._
    //encodeFlashLoanData: con callback
    function test_encodeFlashLoanData_EncodesTokenAmountCallback() external view {
        address token = address(0xA1);
        uint256 amount = 5 ether;
        bytes memory callbackData = hex"deadbeef";

        bytes memory flashData = demo.encodeFlashLoanData(token, amount, callbackData);
        bytes memory expected = abi.encodePacked(token, amount, callbackData, "FLASH_LOAN_V1");

        assertEq(flashData, expected, "Flash loan data mismatch");
        //20 (address) + 32 (uint256) + 4 (callback) + 13 ("FLASH_LOAN_V1")
        assertEq(flashData.length, 69, "Unexpected flash loan data length");
    }

    //11._ encodeFlashLoanData: callback vacío
    //Con un callback vacío solo deben quedar token, amount y la constante final
    function test_encodeFlashLoanData_EmptyCallback() external view {
        address token = address(0xA1);
        uint256 amount = 5 ether;

        bytes memory flashData = demo.encodeFlashLoanData(token, amount, "");
        bytes memory expected = abi.encodePacked(token, amount, "FLASH_LOAN_V1");

        assertEq(flashData, expected, "Flash loan data with empty callback mismatch");
    }

    //12._
    //encodeStakingPoolConfig: datos con timestamp
    function test_encodeStakingPoolConfig_EncodesConfigWithTimestamp() external {
        address token = address(0xA1);
        uint256 rewardRate = 5;
        uint256 lockPeriod = 30 days;
        uint256 maxStakers = 1000;

        uint256 fixedTs = 1_700_000_000;
        vm.warp(fixedTs);

        bytes memory poolConfig =
            demo.encodeStakingPoolConfig(token, rewardRate, lockPeriod, maxStakers);
        bytes memory expected = abi.encodePacked(token, rewardRate, lockPeriod, maxStakers, fixedTs);

        assertEq(poolConfig, expected, "Staking pool config mismatch");
        //20 (address) + 32*4 (uint256)
        assertEq(poolConfig.length, 148, "Unexpected staking pool config length");
    }

    //13._ encodeStakingPoolConfig: depende del timestamp
    //Como depende de block.timestamp, la misma configuración en otro momento debe dar bytes distintos
    function test_encodeStakingPoolConfig_ChangesWithTimestamp() external {
        address token = address(0xA1);

        vm.warp(1_000);
        bytes memory configBefore = demo.encodeStakingPoolConfig(token, 5, 30 days, 1000);

        vm.warp(2_000);
        bytes memory configAfter = demo.encodeStakingPoolConfig(token, 5, 30 days, 1000);

        assertTrue(
            keccak256(configBefore) != keccak256(configAfter), "Timestamp must change the config"
        );
    }

    //14._
    //createUserMultiPoolHash: usuario y pools
    function test_createUserMultiPoolHash_HashesUserAndPools() external view {
        address user = address(0x1234);
        bytes32[] memory poolIds = new bytes32[](2);
        poolIds[0] = keccak256("POOL_1");
        poolIds[1] = keccak256("POOL_2");

        bytes32 userHash = demo.createUserMultiPoolHash(user, poolIds);
        bytes32 expected =
            keccak256(abi.encodePacked(user, poolIds[0], poolIds[1], "MULTI_POOL_USER"));

        assertEq(userHash, expected, "User multi pool hash mismatch");
    }

    //15._
    //Con un arreglo vacío el bucle no se ejecuta: solo quedan el usuario y la constante final
    function test_createUserMultiPoolHash_EmptyPoolIds() external view {
        address user = address(0x1234);
        bytes32[] memory poolIds = new bytes32[](0);

        bytes32 userHash = demo.createUserMultiPoolHash(user, poolIds);
        bytes32 expected = keccak256(abi.encodePacked(user, "MULTI_POOL_USER"));

        assertEq(userHash, expected, "Empty pools hash mismatch");
    }

    //16._
    //El orden de los pools importa: [A, B] y [B, A] deben dar hashes distintos
    function test_createUserMultiPoolHash_OrderMatters() external view {
        address user = address(0x1234);
        bytes32 poolA = keccak256("POOL_A");
        bytes32 poolB = keccak256("POOL_B");

        bytes32[] memory ab = new bytes32[](2);
        ab[0] = poolA;
        ab[1] = poolB;

        bytes32[] memory ba = new bytes32[](2);
        ba[0] = poolB;
        ba[1] = poolA;

        assertTrue(
            demo.createUserMultiPoolHash(user, ab) != demo.createUserMultiPoolHash(user, ba),
            "Pool order must change the hash"
        );
    }

    //17._
    //encodeYieldStrategy: caso normal
    function test_encodeYieldStrategy_EncodesNamePoolsWeights() external view {
        string memory name = "Alpha";

        address[] memory pools = new address[](2);
        pools[0] = address(0x1);
        pools[1] = address(0x2);

        uint256[] memory weights = new uint256[](2);
        weights[0] = 60;
        weights[1] = 40;

        bytes memory strategyData = demo.encodeYieldStrategy(name, pools, weights);
        bytes memory expected = abi.encodePacked(
            name, pools[0], pools[1], weights[0], weights[1], "YIELD_STRATEGY_V1"
        );

        assertEq(strategyData, expected, "Yield strategy data mismatch");
        //5 (name) + 20*2 (pools) + 32*2 (weights) + 17 ("YIELD_STRATEGY_V1")
        assertEq(strategyData.length, 126, "Unexpected strategy data length");
    }

    //18._ encodeYieldStrategy: revierte si las longitudes no coinciden
    //Si pools y weights tienen distinta longitud, la función debe revertir
    function test_encodeYieldStrategy_RevertsOnLengthMismatch() external {
        address[] memory pools = new address[](2);
        pools[0] = address(0x1);
        pools[1] = address(0x2);

        uint256[] memory weights = new uint256[](1);
        weights[0] = 100;

        vm.expectRevert(abi.encodeWithSignature("Error(string)", "Arrays length mismatch"));
        demo.encodeYieldStrategy("Alpha", pools, weights);
    }

    //19._ encodeYieldStrategy: entradas vacías
    //Con todo vacío solo debe quedar la constante final
    function test_encodeYieldStrategy_EmptyInputs() external view {
        address[] memory pools = new address[](0);
        uint256[] memory weights = new uint256[](0);

        bytes memory strategyData = demo.encodeYieldStrategy("", pools, weights);

        assertEq(strategyData, abi.encodePacked("YIELD_STRATEGY_V1"), "Empty strategy mismatch");
    }

    //20._ encodeCrossChainBridgeData
    function test_encodeCrossChainBridgeData_EncodesAllFields() external view {
        bytes memory bridgeData =
            demo.encodeCrossChainBridgeData(1, 42161, address(0xA1), 3 ether, address(0xB2));
        bytes memory expected = abi.encodePacked(
            uint256(1),
            uint256(42161),
            address(0xA1),
            uint256(3 ether),
            address(0xB2),
            "CROSS_CHAIN_BRIDGE"
        );

        assertEq(bridgeData, expected, "Bridge data mismatch");
        //32*3 (uint256) + 20*2 (addresses) + 18 ("CROSS_CHAIN_BRIDGE")
        assertEq(bridgeData.length, 154, "Unexpected bridge data length");
    }

    //21._ encodeTrailingStopOrder
    function test_encodeTrailingStopOrder_EncodesAllFields() external view {
        address user = address(0x1234);
        address token = address(0xA1);

        bytes memory data = demo.encodeTrailingStopOrder(user, token, 10 ether, 5, 2000);
        bytes memory expected = abi.encodePacked(
            user, token, uint256(10 ether), uint256(5), uint256(2000), "TRAILING_STOP_ORDER"
        );

        assertEq(data, expected, "Trailing stop data mismatch");
    }

    //22._ encodeTakeProfitOrder
    function test_encodeTakeProfitOrder_EncodesAllFields() external view {
        address user = address(0x1234);
        address token = address(0xA1);

        bytes memory data = demo.encodeTakeProfitOrder(user, token, 10 ether, 3000);
        bytes memory expected =
            abi.encodePacked(user, token, uint256(10 ether), uint256(3000), "TAKE_PROFIT_ORDER");

        assertEq(data, expected, "Take profit data mismatch");
    }

    //23._ encodeStopLossOrder
    function test_encodeStopLossOrder_EncodesAllFields() external view {
        address user = address(0x1234);
        address token = address(0xA1);

        bytes memory data = demo.encodeStopLossOrder(user, token, 10 ether, 1500, 1600);
        bytes memory expected = abi.encodePacked(
            user, token, uint256(10 ether), uint256(1500), uint256(1600), "STOP_LOSS_ORDER"
        );

        assertEq(data, expected, "Stop loss data mismatch");
    }

    //24._
    //Cada tipo de orden termina en una constante distinta, así que no deben coincidir aunque los datos sean parecidos
    function test_orders_DifferentTypesProduceDifferentData() external view {
        address user = address(0x1234);
        address token = address(0xA1);

        bytes memory takeProfit = demo.encodeTakeProfitOrder(user, token, 10 ether, 3000);
        bytes memory stopLoss = demo.encodeStopLossOrder(user, token, 10 ether, 3000, 0);

        assertTrue(keccak256(takeProfit) != keccak256(stopLoss), "Order types must not collide");
    }

    //25._ createDeFiTransactionId: hash esperado
    function test_createDeFiTransactionId_ReturnsExpectedHash() external view {
        string memory txType = "SWAP";
        address user = address(0x1234);

        bytes32 txId = demo.createDeFiTransactionId(txType, user, 1_700_000_000, 1);
        bytes32 expected = keccak256(
            abi.encodePacked(txType, user, uint256(1_700_000_000), uint256(1), "DEFI_TX")
        );

        assertEq(txId, expected, "Transaction id mismatch");
    }

    //26._ createDeFiTransactionId: el nonce cambia el id
    //Mismo usuario, mismo tipo y mismo timestamp: lo único que cambia es el nonce, y por eso el id debe cambiar
    function test_createDeFiTransactionId_DifferentNonceDifferentId() external view {
        address user = address(0x1234);

        bytes32 id1 = demo.createDeFiTransactionId("SWAP", user, 1_700_000_000, 1);
        bytes32 id2 = demo.createDeFiTransactionId("SWAP", user, 1_700_000_000, 2);

        assertTrue(id1 != id2, "Different nonce must yield different id");
    }

    //27._ Fuzz: el poolId no depende del orden de los tokens
    //Fuzz: para cualquier par de tokens y fee, el orden de los tokens no debe cambiar el poolId
    function testFuzz_createPoolIdentifier_OrderIndependent(
        address tokenA,
        address tokenB,
        uint24 fee
    ) external view {
        assertEq(
            demo.createPoolIdentifier(tokenA, tokenB, fee),
            demo.createPoolIdentifier(tokenB, tokenA, fee),
            "Pool id must not depend on token order"
        );
    }

    //28._ Fuzz: fees distintos dan poolId distintos
    //Fuzz: distintos fees (con los mismos tokens) siempre dan poolId distintos
    function testFuzz_createPoolIdentifier_DifferentFeeDifferentId(
        address tokenA,
        address tokenB,
        uint24 feeA,
        uint24 feeB
    ) external view {
        vm.assume(feeA != feeB);

        assertTrue(
            demo.createPoolIdentifier(tokenA, tokenB, feeA)
                != demo.createPoolIdentifier(tokenA, tokenB, feeB),
            "Different fees must yield different ids"
        );
    }

    //29._ Fuzz: el hash de la posición siempre es el keccak de sus datos
    //Fuzz: el hash de encodeTradingPosition siempre es el keccak256 de sus datos, para cualquier entrada
    function testFuzz_encodeTradingPosition_HashMatchesData(
        address user,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut
    ) external view {
        (bytes32 positionId, bytes memory encodedData) =
            demo.encodeTradingPosition(user, tokenIn, tokenOut, amountIn, minAmountOut);

        assertEq(positionId, keccak256(encodedData), "Position id must be keccak of data");
        //20*3 (addresses) + 32*3 (amountIn, minAmountOut, timestamp)
        assertEq(encodedData.length, 156, "Unexpected trading position length");
    }

    //30._ Fuzz: longitud de encodeSwapData
    //Fuzz: encodeSwapData con arreglos de igual longitud siempre mide 20*n + 32*n + 32 bytes
    function testFuzz_encodeSwapData_LengthMatchesInputs(uint8 n, uint256 deadline) external view {
        uint256 len = bound(n, 0, 10);

        address[] memory path = new address[](len);
        uint256[] memory amounts = new uint256[](len);
        for (uint256 i; i < len; i++) {
            path[i] = address(uint160(i + 1));
            amounts[i] = i + 100;
        }

        bytes memory swapData = demo.encodeSwapData(path, amounts, deadline);

        assertEq(swapData.length, len * 20 + len * 32 + 32, "Unexpected swap data length");
    }
}
